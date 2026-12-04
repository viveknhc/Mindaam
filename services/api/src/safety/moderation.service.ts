import { Inject, Injectable, Logger } from '@nestjs/common';
import {
  DetectModerationLabelsCommand,
  RekognitionClient,
} from '@aws-sdk/client-rekognition';
import { BillingService } from '../billing/billing.service';
import { AppError } from '../common/errors';
import { ENV } from '../config/config.module';
import type { Env } from '../config/env';
import { PrismaService } from '../prisma/prisma.service';
import { SafetyService } from './safety.service';

export interface FrameVerdict {
  safe: boolean;
  labels: string[];
  confidence: number;
}

/** Labels that end a call at once. Names follow AWS Rekognition moderation labels. */
export const BLOCKING_LABELS = [
  'Explicit Nudity',
  'Explicit',
  'Sexual Activity',
  'Graphic Male Nudity',
  'Graphic Female Nudity',
];
export const MIN_CONFIDENCE = 85;

export function judgeLabels(
  labels: { name: string; confidence: number }[],
): FrameVerdict {
  const hits = labels.filter(
    (l) => l.confidence >= MIN_CONFIDENCE && BLOCKING_LABELS.includes(l.name),
  );
  return {
    safe: hits.length === 0,
    labels: hits.map((h) => h.name),
    confidence: hits.reduce((m, h) => Math.max(m, h.confidence), 0),
  };
}

/**
 * During a video call each phone uploads a small snapshot of its own camera
 * every 20 seconds. An unsafe frame ends the call, files a system report and
 * suspends the sender until a moderator reviews it.
 */
@Injectable()
export class ModerationService {
  private readonly logger = new Logger('Moderation');

  constructor(
    private readonly prisma: PrismaService,
    private readonly billing: BillingService,
    private readonly safety: SafetyService,
    @Inject(ENV) private readonly env: Env,
  ) {}

  async scan(image: Buffer): Promise<FrameVerdict> {
    if (this.env.MODERATION_DRIVER === 'none')
      return { safe: true, labels: [], confidence: 0 };
    const client = new RekognitionClient({ region: this.env.S3_REGION });
    const out = await client.send(
      new DetectModerationLabelsCommand({
        Image: { Bytes: image },
        MinConfidence: 60,
      }),
    );
    return judgeLabels(
      (out.ModerationLabels ?? []).map((l) => ({
        name: l.Name ?? '',
        confidence: l.Confidence ?? 0,
      })),
    );
  }

  async checkFrame(
    userId: string,
    callId: string,
    imageBase64: string,
  ): Promise<{ safe: boolean; callEnded: boolean }> {
    const call = await this.prisma.call.findUnique({ where: { id: callId } });
    if (!call || (call.callerId !== userId && call.hostId !== userId))
      throw new AppError('NOT_FOUND', 'Call not found.');
    if (call.status !== 'LIVE' || call.type !== 'VIDEO')
      return { safe: true, callEnded: false };
    const image = Buffer.from(imageBase64, 'base64');
    if (image.length > 200_000)
      throw new AppError('VALIDATION_FAILED', 'Snapshot is too large.');

    const verdict = await this.scan(image);
    if (verdict.safe) return { safe: true, callEnded: false };

    this.logger.warn(
      { callId, userId, labels: verdict.labels },
      'unsafe frame',
    );
    const other = call.callerId === userId ? call.hostId : call.callerId;
    await this.billing.endCall(callId, 'MODERATION', null);
    await this.prisma.report.create({
      data: {
        reporterId: other,
        reportedId: userId,
        callId,
        reason: 'NUDITY_OR_SEXUAL',
        details: `Automatic: ${verdict.labels.join(', ')} (${Math.round(verdict.confidence)}%)`,
      },
    });
    await this.safety.suspend(
      userId,
      'Automatic suspension: unsafe video content detected',
    );
    return { safe: false, callEnded: true };
  }
}
