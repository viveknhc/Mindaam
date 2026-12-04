import { Inject, Injectable } from '@nestjs/common';
import { BillingService } from '../billing/billing.service';
import { AppError } from '../common/errors';
import { ENV } from '../config/config.module';
import type { Env } from '../config/env';
import { PrismaService } from '../prisma/prisma.service';
import { PresenceService } from '../presence/presence.service';
import { RealtimeService } from '../realtime/realtime.service';
import { TokenService } from '../auth/token.service';

/** Distinct people reporting one user within this window triggers an automatic suspension. */
export const AUTO_SUSPEND_REPORTERS = 3;
export const AUTO_SUSPEND_WINDOW_DAYS = 7;

export const REPORT_REASONS = [
  'NUDITY_OR_SEXUAL',
  'HARASSMENT',
  'UNDERAGE',
  'FAKE_PROFILE',
  'ASKED_FOR_MONEY_OR_CONTACT',
  'HATE_OR_VIOLENCE',
  'OTHER',
] as const;
export type ReportReason = (typeof REPORT_REASONS)[number];

@Injectable()
export class SafetyService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly billing: BillingService,
    private readonly presence: PresenceService,
    private readonly realtime: RealtimeService,
    private readonly tokens: TokenService,
    @Inject(ENV) private readonly env: Env,
  ) {}

  support() {
    return {
      email: this.env.SUPPORT_EMAIL,
      hours: 'Every day, 9am to 9pm IST',
      responseTime: 'Within 24 hours',
    };
  }

  async block(blockerId: string, blockedId: string): Promise<void> {
    if (blockerId === blockedId)
      throw new AppError('VALIDATION_FAILED', 'You cannot block yourself.');
    const target = await this.prisma.user.findUnique({
      where: { id: blockedId },
      select: { id: true },
    });
    if (!target) throw new AppError('NOT_FOUND', 'User not found.');
    await this.prisma.block.upsert({
      where: { blockerId_blockedId: { blockerId, blockedId } },
      create: { blockerId, blockedId },
      update: {},
    });
    // End any live call between them.
    const live = await this.prisma.call.findFirst({
      where: {
        status: 'LIVE',
        OR: [
          { callerId: blockerId, hostId: blockedId },
          { callerId: blockedId, hostId: blockerId },
        ],
      },
    });
    if (live)
      await this.billing.endCall(
        live.id,
        blockerId === live.callerId ? 'CALLER_HUNG_UP' : 'HOST_HUNG_UP',
        blockerId,
      );
  }

  async unblock(blockerId: string, blockedId: string): Promise<void> {
    await this.prisma.block.deleteMany({ where: { blockerId, blockedId } });
  }

  async listBlocked(blockerId: string) {
    const rows = await this.prisma.block.findMany({
      where: { blockerId },
      include: {
        blocked: { select: { id: true, name: true, photoUrls: true } },
      },
      orderBy: { createdAt: 'desc' },
    });
    return rows.map((r) => ({
      id: r.blocked.id,
      name: r.blocked.name,
      photoUrl: r.blocked.photoUrls[0] ?? null,
      blockedAt: r.createdAt,
    }));
  }

  /** Everyone this user blocked or was blocked by. */
  async blockedEitherWay(userId: string): Promise<Set<string>> {
    const rows = await this.prisma.block.findMany({
      where: { OR: [{ blockerId: userId }, { blockedId: userId }] },
      select: { blockerId: true, blockedId: true },
    });
    return new Set(
      rows.map((r) => (r.blockerId === userId ? r.blockedId : r.blockerId)),
    );
  }

  async isBlockedEitherWay(a: string, b: string): Promise<boolean> {
    const n = await this.prisma.block.count({
      where: {
        OR: [
          { blockerId: a, blockedId: b },
          { blockerId: b, blockedId: a },
        ],
      },
    });
    return n > 0;
  }

  /**
   * File a report. If it is about a live call, the call ends at once.
   * Three different reporters in seven days suspends the account automatically
   * until a moderator reviews it.
   */
  async report(
    reporterId: string,
    input: {
      reportedId: string;
      callId?: string;
      reason: ReportReason;
      details?: string;
    },
  ): Promise<{ reportId: string; callEnded: boolean; autoSuspended: boolean }> {
    if (reporterId === input.reportedId)
      throw new AppError('VALIDATION_FAILED', 'You cannot report yourself.');
    const reported = await this.prisma.user.findUnique({
      where: { id: input.reportedId },
      select: { id: true },
    });
    if (!reported) throw new AppError('NOT_FOUND', 'User not found.');

    let callEnded = false;
    if (input.callId) {
      const call = await this.prisma.call.findUnique({
        where: { id: input.callId },
      });
      const involved =
        call &&
        ((call.callerId === reporterId && call.hostId === input.reportedId) ||
          (call.hostId === reporterId && call.callerId === input.reportedId));
      if (!involved) throw new AppError('NOT_FOUND', 'Call not found.');
      if (call.status === 'LIVE') {
        callEnded = Boolean(
          await this.billing.endCall(call.id, 'REPORTED', reporterId),
        );
      }
    }

    const report = await this.prisma.report.create({
      data: {
        reporterId,
        reportedId: input.reportedId,
        callId: input.callId,
        reason: input.reason,
        details: input.details,
      },
    });
    const autoSuspended = await this.maybeAutoSuspend(input.reportedId);
    return { reportId: report.id, callEnded, autoSuspended };
  }

  async maybeAutoSuspend(userId: string): Promise<boolean> {
    const since = new Date(Date.now() - AUTO_SUSPEND_WINDOW_DAYS * 86_400_000);
    const reporters = await this.prisma.report.findMany({
      where: {
        reportedId: userId,
        createdAt: { gte: since },
        status: { not: 'DISMISSED' },
      },
      distinct: ['reporterId'],
      select: { reporterId: true },
    });
    if (reporters.length < AUTO_SUSPEND_REPORTERS) return false;
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { status: true },
    });
    if (user?.status !== 'ACTIVE') return false;
    await this.suspend(
      userId,
      `Automatically suspended after reports from ${reporters.length} people`,
    );
    return true;
  }

  async suspend(userId: string, reason: string): Promise<void> {
    await this.prisma.user.update({
      where: { id: userId },
      data: { status: 'SUSPENDED', suspendedReason: reason },
    });
    await this.presence.forceOffline(userId);
    const live = await this.prisma.call.findMany({
      where: { status: 'LIVE', OR: [{ callerId: userId }, { hostId: userId }] },
      select: { id: true },
    });
    for (const c of live) await this.billing.endCall(c.id, 'MODERATION', null);
    this.realtime.toUser(userId, { type: 'account:suspended', reason });
  }

  async blockAccount(userId: string, reason: string): Promise<void> {
    await this.suspend(userId, reason);
    await this.prisma.user.update({
      where: { id: userId },
      data: { status: 'BLOCKED' },
    });
    await this.tokens.revokeAll(userId);
  }

  async reinstate(userId: string): Promise<void> {
    await this.prisma.user.update({
      where: { id: userId },
      data: { status: 'ACTIVE', suspendedReason: null },
    });
  }
}
