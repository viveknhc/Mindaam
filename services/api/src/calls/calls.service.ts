import { randomUUID } from 'node:crypto';
import { Inject, Injectable, Logger } from '@nestjs/common';
import type { Call, CallType } from '@prisma/client';
import { BillingService, EndSummary } from '../billing/billing.service';
import { isBillingMismatch } from '../billing/billing.rules';
import { AppError } from '../common/errors';
import { ENV } from '../config/config.module';
import type { Env } from '../config/env';
import { PushService } from '../notifications/push.service';
import { PrismaService } from '../prisma/prisma.service';
import { PresenceService } from '../presence/presence.service';
import { RealtimeService } from '../realtime/realtime.service';
import { SafetyService } from '../safety/safety.service';
import { isProfileComplete } from '../users/users.service';
import { PricingService } from '../wallet/pricing.service';
import { AgoraService } from './agora.service';

export interface StartedCall {
  callId: string;
  status: 'RINGING';
  type: CallType;
  coinsPerMinute: number;
  ringTimeoutSeconds: number;
}

export interface JoinInfo {
  callId: string;
  channelName: string;
  rtcToken: string;
  appId: string;
}

/** Busy keys outlive a ringing call slightly and are refreshed while live. */
const BUSY_TTL_LIVE_SECONDS = 3 * 60 * 60;

/**
 * Call lifecycle: RINGING → LIVE → ENDED, or RINGING → DECLINED / CANCELLED /
 * MISSED. Money moves only in BillingService.
 */
@Injectable()
export class CallsService {
  private readonly logger = new Logger('Calls');

  constructor(
    private readonly prisma: PrismaService,
    private readonly presence: PresenceService,
    private readonly billing: BillingService,
    private readonly pricing: PricingService,
    private readonly safety: SafetyService,
    private readonly agora: AgoraService,
    private readonly realtime: RealtimeService,
    private readonly push: PushService,
    @Inject(ENV) private readonly env: Env,
  ) {}

  async start(
    callerId: string,
    hostId: string,
    type: CallType,
  ): Promise<StartedCall> {
    const caller = await this.prisma.user.findUniqueOrThrow({
      where: { id: callerId },
    });
    if (caller.gender !== 'MALE')
      throw new AppError('NOT_A_CALLER', 'Only callers can start calls.');
    if (caller.status !== 'ACTIVE')
      throw new AppError('ACCOUNT_SUSPENDED', 'Your account is not active.');
    if (!isProfileComplete(caller)) {
      throw new AppError(
        'PROFILE_INCOMPLETE',
        'Finish your profile before making a call.',
      );
    }
    const host = await this.prisma.user.findUnique({
      where: { id: hostId },
      include: { host: { select: { verificationStatus: true } } },
    });
    if (
      !host ||
      host.gender !== 'FEMALE' ||
      host.status !== 'ACTIVE' ||
      host.host?.verificationStatus !== 'APPROVED'
    ) {
      throw new AppError('NOT_FOUND', 'This host is not available.');
    }
    if (await this.safety.isBlockedEitherWay(callerId, hostId)) {
      throw new AppError('BLOCKED_USER', 'You cannot call this person.');
    }
    if (!(await this.presence.isOnline(hostId))) {
      throw new AppError(
        'HOST_OFFLINE',
        'She has just gone offline. Try someone else.',
      );
    }

    const prices = await this.pricing.current();
    const coinsPerMinute =
      type === 'VIDEO'
        ? prices.videoCoinsPerMinute
        : prices.audioCoinsPerMinute;
    const hostPaisePerMinute =
      type === 'VIDEO'
        ? prices.hostVideoPaisePerMinute
        : prices.hostAudioPaisePerMinute;
    await this.billing.assertCanStart(callerId, coinsPerMinute);

    const callId = randomUUID();
    const ringTtl = this.env.CALL_RING_TIMEOUT_SECONDS + 15;
    if (!(await this.presence.markBusy(callerId, callId, ringTtl))) {
      throw new AppError('CALLER_BUSY', 'You are already in a call.');
    }
    if (!(await this.presence.markBusy(hostId, callId, ringTtl))) {
      await this.presence.clearBusy(callerId, callId);
      throw new AppError('HOST_BUSY', 'She is on another call right now.');
    }

    try {
      await this.prisma.call.create({
        data: {
          id: callId,
          callerId,
          hostId,
          type,
          channelName: `c_${callId.replace(/-/g, '')}`,
          coinsPerMinute,
          hostPaisePerMinute,
        },
      });
    } catch (err) {
      await this.presence.clearBusy(callerId, callId);
      await this.presence.clearBusy(hostId, callId);
      throw err;
    }
    await this.bumpSession(hostId, 'callsOffered');

    this.realtime.toUser(hostId, {
      type: 'call:incoming',
      callId,
      callerId,
      callerName: caller.name,
      callType: type,
    });
    await this.push.incomingCall(hostId, {
      callId,
      callerName: caller.name ?? 'Someone',
      callType: type,
    });

    return {
      callId,
      status: 'RINGING',
      type,
      coinsPerMinute,
      ringTimeoutSeconds: this.env.CALL_RING_TIMEOUT_SECONDS,
    };
  }

  async accept(hostId: string, callId: string): Promise<JoinInfo> {
    const pre = await this.getOwned(callId, hostId, 'host');
    if (pre.status !== 'RINGING')
      throw new AppError('CALL_NOT_ACTIVE', 'This call is no longer ringing.');
    if (
      Date.now() - pre.createdAt.getTime() >
      this.env.CALL_RING_TIMEOUT_SECONDS * 1000
    ) {
      await this.markMissed(pre.id);
      throw new AppError('CALL_NOT_ACTIVE', 'This call has timed out.');
    }
    let call: Call;
    try {
      call = await this.billing.startLiveCall(callId);
    } catch (err) {
      if (err instanceof AppError && err.code === 'INSUFFICIENT_COINS') {
        await this.closeRinging(callId, 'FAILED');
      }
      throw err;
    }
    await this.presence.extendBusy(
      call.callerId,
      call.id,
      BUSY_TTL_LIVE_SECONDS,
    );
    await this.presence.extendBusy(call.hostId, call.id, BUSY_TTL_LIVE_SECONDS);
    await this.bumpSession(hostId, 'callsAnswered');

    this.realtime.toUser(call.callerId, {
      type: 'call:accepted',
      callId: call.id,
      channelName: call.channelName,
      rtcToken: this.agora.rtcToken(call.channelName, call.callerId),
      appId: this.agora.appId,
    });
    return {
      callId: call.id,
      channelName: call.channelName,
      rtcToken: this.agora.rtcToken(call.channelName, hostId),
      appId: this.agora.appId,
    };
  }

  /** The caller fetches the join details again (e.g. after reconnecting). */
  async joinInfo(userId: string, callId: string): Promise<JoinInfo> {
    const call = await this.getOwned(callId, userId, 'either');
    if (call.status !== 'LIVE')
      throw new AppError('CALL_NOT_ACTIVE', 'This call is not live.');
    return {
      callId,
      channelName: call.channelName,
      rtcToken: this.agora.rtcToken(call.channelName, userId),
      appId: this.agora.appId,
    };
  }

  async decline(hostId: string, callId: string): Promise<void> {
    const call = await this.getOwned(callId, hostId, 'host');
    if (call.status !== 'RINGING') return;
    if (await this.closeRinging(callId, 'DECLINED')) {
      this.realtime.toUser(call.callerId, { type: 'call:declined', callId });
    }
  }

  async cancel(callerId: string, callId: string): Promise<void> {
    const call = await this.getOwned(callId, callerId, 'caller');
    if (call.status !== 'RINGING') return;
    if (await this.closeRinging(callId, 'CANCELLED')) {
      this.realtime.toUser(call.hostId, { type: 'call:cancelled', callId });
    }
  }

  async hangUp(userId: string, callId: string): Promise<EndSummary | null> {
    const call = await this.getOwned(callId, userId, 'either');
    if (call.status === 'RINGING') {
      if (userId === call.callerId) await this.cancel(userId, callId);
      else await this.decline(userId, callId);
      return null;
    }
    if (call.status !== 'LIVE') return null;
    return this.billing.endCall(
      callId,
      userId === call.callerId ? 'CALLER_HUNG_UP' : 'HOST_HUNG_UP',
      userId,
    );
  }

  async heartbeat(userId: string, callId: string): Promise<boolean> {
    const call = await this.prisma.call.findUnique({
      where: { id: callId },
      select: { status: true, callerId: true, hostId: true },
    });
    if (
      !call ||
      call.status !== 'LIVE' ||
      (call.callerId !== userId && call.hostId !== userId)
    )
      return false;
    await this.billing.recordHeartbeat(callId, userId);
    return true;
  }

  /** Scheduler: ringing calls past the timeout become MISSED. */
  async expireRinging(now = Date.now()): Promise<number> {
    const cutoff = new Date(now - this.env.CALL_RING_TIMEOUT_SECONDS * 1000);
    const stale = await this.prisma.call.findMany({
      where: { status: 'RINGING', createdAt: { lt: cutoff } },
      select: { id: true },
    });
    for (const { id } of stale) await this.markMissed(id);
    return stale.length;
  }

  async rate(
    callerId: string,
    callId: string,
    stars: number,
    comment?: string,
  ): Promise<void> {
    const call = await this.getOwned(callId, callerId, 'caller');
    if (call.status !== 'ENDED')
      throw new AppError(
        'CALL_NOT_ACTIVE',
        'You can rate a call after it ends.',
      );
    const existing = await this.prisma.callRating.findUnique({
      where: { callId },
    });
    if (existing)
      throw new AppError('CONFLICT', 'You have already rated this call.');
    await this.prisma.$transaction([
      this.prisma.callRating.create({
        data: { callId, raterId: callerId, stars, comment },
      }),
      this.prisma.hostProfile.update({
        where: { userId: call.hostId },
        data: {
          ratingSum: { increment: stars },
          ratingCount: { increment: 1 },
        },
      }),
    ]);
  }

  async history(userId: string, cursor?: string, limit = 20) {
    const take = Math.min(Math.max(limit, 1), 50);
    const rows = await this.prisma.call.findMany({
      where: { OR: [{ callerId: userId }, { hostId: userId }] },
      orderBy: { createdAt: 'desc' },
      take: take + 1,
      ...(cursor ? { cursor: { id: cursor }, skip: 1 } : {}),
      include: {
        caller: { select: { id: true, name: true, photoUrls: true } },
        host: { select: { id: true, name: true, photoUrls: true } },
        rating: { select: { stars: true } },
      },
    });
    const items = rows.slice(0, take).map((c) => {
      const asCaller = c.callerId === userId;
      const other = asCaller ? c.host : c.caller;
      return {
        id: c.id,
        type: c.type,
        status: c.status,
        direction: asCaller ? 'outgoing' : 'incoming',
        other: {
          id: other.id,
          name: other.name,
          photoUrl: other.photoUrls[0] ?? null,
        },
        createdAt: c.createdAt,
        durationSeconds:
          c.acceptedAt && c.endedAt
            ? Math.round((c.endedAt.getTime() - c.acceptedAt.getTime()) / 1000)
            : 0,
        coinsCharged: asCaller ? c.coinsCharged : undefined,
        hostEarningPaise: asCaller ? undefined : c.hostEarningPaise,
        endReason: c.endReason,
        rated: Boolean(c.rating),
      };
    });
    return { items, nextCursor: rows.length > take ? rows[take - 1].id : null };
  }

  /** Agora usage webhook: compare measured seconds with what we billed. */
  async recordSdkUsage(channelName: string, seconds: number): Promise<void> {
    const call = await this.prisma.call.findUnique({ where: { channelName } });
    if (!call) return;
    const mismatch =
      call.status === 'ENDED' && isBillingMismatch(call.billedMinutes, seconds);
    await this.prisma.call.update({
      where: { id: call.id },
      data: { sdkReportedSeconds: seconds, billingMismatch: mismatch },
    });
    if (mismatch)
      this.logger.warn(
        { callId: call.id, seconds, billed: call.billedMinutes },
        'billing mismatch',
      );
  }

  // ---- internals ----

  private async getOwned(
    callId: string,
    userId: string,
    as: 'host' | 'caller' | 'either',
  ): Promise<Call> {
    const call = await this.prisma.call.findUnique({ where: { id: callId } });
    const ok =
      call &&
      ((as === 'host' && call.hostId === userId) ||
        (as === 'caller' && call.callerId === userId) ||
        (as === 'either' &&
          (call.hostId === userId || call.callerId === userId)));
    if (!call || !ok) throw new AppError('NOT_FOUND', 'Call not found.');
    return call;
  }

  /** Move a RINGING call to a final state exactly once. Returns false if someone else already did. */
  private async closeRinging(
    callId: string,
    status: 'DECLINED' | 'CANCELLED' | 'MISSED' | 'FAILED',
  ): Promise<boolean> {
    const endReason = {
      DECLINED: 'HOST_DECLINED',
      CANCELLED: 'CALLER_CANCELLED',
      MISSED: 'RING_TIMEOUT',
      FAILED: 'INSUFFICIENT_COINS',
    } as const;
    const res = await this.prisma.call.updateMany({
      where: { id: callId, status: 'RINGING' },
      data: { status, endedAt: new Date(), endReason: endReason[status] },
    });
    if (res.count === 0) return false;
    const call = await this.prisma.call.findUniqueOrThrow({
      where: { id: callId },
    });
    await this.presence.clearBusy(call.callerId, callId);
    await this.presence.clearBusy(call.hostId, callId);
    return true;
  }

  private async markMissed(callId: string): Promise<void> {
    if (await this.closeRinging(callId, 'MISSED')) {
      const call = await this.prisma.call.findUniqueOrThrow({
        where: { id: callId },
        include: { caller: { select: { name: true } } },
      });
      this.realtime.toUser(call.callerId, { type: 'call:missed', callId });
      this.realtime.toUser(call.hostId, { type: 'call:missed', callId });
      await this.push.missedCall(call.hostId, call.caller.name ?? 'Someone');
    }
  }

  private async bumpSession(
    hostId: string,
    field: 'callsOffered' | 'callsAnswered',
  ): Promise<void> {
    const sessionId = await this.presence.sessionId(hostId);
    if (sessionId) {
      await this.prisma.onlineSession.updateMany({
        where: { id: sessionId },
        data: { [field]: { increment: 1 } },
      });
    }
  }
}
