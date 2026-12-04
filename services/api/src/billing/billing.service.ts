import { Inject, Injectable, Logger } from '@nestjs/common';
import type { Call, CallEndReason, Prisma } from '@prisma/client';
import { AppError } from '../common/errors';
import { ENV } from '../config/config.module';
import type { Env } from '../config/env';
import { PrismaService } from '../prisma/prisma.service';
import { PresenceService } from '../presence/presence.service';
import { RealtimeService } from '../realtime/realtime.service';
import { RedisService } from '../redis/redis.service';
import {
  EndReason,
  MINUTE_MS,
  callDurationSeconds,
  canAffordFirstMinute,
  decideTick,
  shouldRefundFirstMinute,
} from './billing.rules';

type Tx = Prisma.TransactionClient;

export const heartbeatKey = (callId: string, userId: string) =>
  `hb:${callId}:${userId}`;

export interface EndSummary {
  callId: string;
  reason: CallEndReason;
  billedMinutes: number;
  coinsCharged: number;
  hostEarningPaise: number;
  durationSeconds: number;
  refunded: boolean;
}

/**
 * Moves coins and earnings for calls. Every change happens inside one database
 * transaction that locks the call row and the caller's wallet row, and every
 * movement is a ledger row with a unique (callId, type, minuteIndex) key, so a
 * retried or duplicated tick can never charge the same minute twice.
 */
@Injectable()
export class BillingService {
  private readonly logger = new Logger('Billing');

  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
    private readonly presence: PresenceService,
    private readonly realtime: RealtimeService,
    @Inject(ENV) private readonly env: Env,
  ) {}

  async balance(userId: string): Promise<number> {
    const w = await this.prisma.wallet.findUnique({
      where: { userId },
      select: { coinBalance: true },
    });
    return w?.coinBalance ?? 0;
  }

  async assertCanStart(
    callerId: string,
    coinsPerMinute: number,
  ): Promise<void> {
    const balance = await this.balance(callerId);
    if (!canAffordFirstMinute(balance, coinsPerMinute)) {
      throw new AppError(
        'INSUFFICIENT_COINS',
        'You need more coins to start this call.',
        {
          coinBalance: balance,
          coinsPerMinute,
        },
      );
    }
  }

  /** Host accepted: charge minute 0 and mark the call LIVE. */
  async startLiveCall(callId: string, now = new Date()): Promise<Call> {
    const call = await this.prisma.$transaction(async (tx) => {
      const c = await this.lockCall(tx, callId);
      if (c.status !== 'RINGING')
        throw new AppError(
          'CALL_NOT_ACTIVE',
          'This call is no longer ringing.',
        );
      const balance = await this.lockWallet(tx, c.callerId);
      if (!canAffordFirstMinute(balance, c.coinsPerMinute)) {
        throw new AppError(
          'INSUFFICIENT_COINS',
          'The caller does not have enough coins.',
        );
      }
      await this.chargeMinute(tx, c, 0);
      return tx.call.update({
        where: { id: c.id },
        data: {
          status: 'LIVE',
          acceptedAt: now,
          nextChargeAt: new Date(now.getTime() + MINUTE_MS),
          billedMinutes: 1,
          coinsCharged: c.coinsPerMinute,
          hostEarningPaise: c.hostPaisePerMinute,
        },
      });
    });
    await this.redis.client.set(
      heartbeatKey(call.id, call.callerId),
      String(now.getTime()),
      'EX',
      300,
    );
    await this.redis.client.set(
      heartbeatKey(call.id, call.hostId),
      String(now.getTime()),
      'EX',
      300,
    );
    await this.emitCharged(call, 0);
    return call;
  }

  async recordHeartbeat(
    callId: string,
    userId: string,
    now = Date.now(),
  ): Promise<void> {
    await this.redis.client.set(
      heartbeatKey(callId, userId),
      String(now),
      'EX',
      300,
    );
  }

  /** Run one billing step for every live call. Called by the scheduler. */
  async tickAll(now = Date.now()): Promise<{ charged: number; ended: number }> {
    const live = await this.prisma.call.findMany({
      where: { status: 'LIVE' },
      select: { id: true },
    });
    let charged = 0;
    let ended = 0;
    for (const { id } of live) {
      try {
        const r = await this.tick(id, now);
        if (r === 'charged') charged++;
        if (r === 'ended') ended++;
      } catch (err) {
        this.logger.error({ err, callId: id }, 'billing tick failed');
      }
    }
    return { charged, ended };
  }

  async tick(
    callId: string,
    now = Date.now(),
  ): Promise<'waited' | 'charged' | 'ended' | 'skipped'> {
    const pre = await this.prisma.call.findUnique({ where: { id: callId } });
    if (!pre || pre.status !== 'LIVE' || !pre.acceptedAt || !pre.nextChargeAt)
      return 'skipped';
    const [callerSeen, hostSeen] = await this.redis.client.mget(
      heartbeatKey(callId, pre.callerId),
      heartbeatKey(callId, pre.hostId),
    );
    const balance = await this.balance(pre.callerId);
    const decision = decideTick({
      now,
      acceptedAt: pre.acceptedAt.getTime(),
      nextChargeAt: pre.nextChargeAt.getTime(),
      coinBalance: balance,
      coinsPerMinute: pre.coinsPerMinute,
      callerSeenAt: callerSeen ? Number(callerSeen) : null,
      hostSeenAt: hostSeen ? Number(hostSeen) : null,
      graceMs: this.env.CALL_HEARTBEAT_GRACE_SECONDS * 1000,
    });

    if (decision.action === 'wait') {
      if (decision.lowBalance && decision.msUntilCharge <= 30_000) {
        this.realtime.toUser(pre.callerId, {
          type: 'call:low-balance',
          callId,
          coinBalance: balance,
          secondsLeft: Math.ceil(decision.msUntilCharge / 1000),
        });
      }
      return 'waited';
    }

    if (decision.action === 'end') {
      await this.endCall(
        callId,
        decision.reason,
        null,
        new Date(decision.endAt),
      );
      return 'ended';
    }

    let chargedMinute = -1;
    let updated: Call | null = null;
    try {
      updated = await this.prisma.$transaction(async (tx) => {
        const c = await this.lockCall(tx, callId);
        if (
          c.status !== 'LIVE' ||
          !c.nextChargeAt ||
          c.nextChargeAt.getTime() > now
        )
          return null;
        const bal = await this.lockWallet(tx, c.callerId);
        if (bal < c.coinsPerMinute) return null; // ended by the next tick
        chargedMinute = c.billedMinutes;
        await this.chargeMinute(tx, c, chargedMinute);
        return tx.call.update({
          where: { id: c.id },
          data: {
            billedMinutes: { increment: 1 },
            coinsCharged: { increment: c.coinsPerMinute },
            hostEarningPaise: { increment: c.hostPaisePerMinute },
            nextChargeAt: new Date(c.nextChargeAt.getTime() + MINUTE_MS),
          },
        });
      });
    } catch (err) {
      if (isUniqueViolation(err)) return 'skipped'; // another worker already charged this minute
      throw err;
    }
    if (!updated) return 'skipped';
    await this.emitCharged(updated, chargedMinute);
    if (decision.lowBalanceAfter) {
      const bal = await this.balance(updated.callerId);
      this.realtime.toUser(updated.callerId, {
        type: 'call:low-balance',
        callId,
        coinBalance: bal,
        secondsLeft: Math.ceil(
          ((updated.nextChargeAt?.getTime() ?? now) - now) / 1000,
        ),
      });
    }
    return 'charged';
  }

  /** Close a LIVE call, refund a too-short first minute, and tell both phones. */
  async endCall(
    callId: string,
    reason: EndReason,
    endedBy: string | null,
    endAt: Date = new Date(),
  ): Promise<EndSummary | null> {
    let refunded = false;
    const call = await this.prisma.$transaction(async (tx) => {
      const c = await this.lockCall(tx, callId);
      if (c.status !== 'LIVE' || !c.acceptedAt) return null;
      const endedAt = endAt < c.acceptedAt ? c.acceptedAt : endAt;
      const durationMs = endedAt.getTime() - c.acceptedAt.getTime();
      let coinsCharged = c.coinsCharged;
      let hostEarningPaise = c.hostEarningPaise;
      if (shouldRefundFirstMinute(reason, durationMs, c.billedMinutes)) {
        await this.refundMinute(tx, c, 0);
        coinsCharged -= c.coinsPerMinute;
        hostEarningPaise -= c.hostPaisePerMinute;
        refunded = true;
      }
      const seconds = callDurationSeconds(
        c.acceptedAt.getTime(),
        endedAt.getTime(),
      );
      await tx.hostProfile.updateMany({
        where: { userId: c.hostId },
        data: { totalCallSeconds: { increment: seconds } },
      });
      return tx.call.update({
        where: { id: c.id },
        data: {
          status: 'ENDED',
          endedAt,
          endReason: reason,
          endedBy,
          coinsCharged,
          hostEarningPaise,
          nextChargeAt: null,
        },
      });
    });
    if (!call) return null;
    await Promise.all([
      this.presence.clearBusy(call.callerId, call.id),
      this.presence.clearBusy(call.hostId, call.id),
      this.redis.client.del(
        heartbeatKey(call.id, call.callerId),
        heartbeatKey(call.id, call.hostId),
      ),
    ]);
    const summary: EndSummary = {
      callId: call.id,
      reason: call.endReason!,
      billedMinutes: refunded ? call.billedMinutes - 1 : call.billedMinutes,
      coinsCharged: call.coinsCharged,
      hostEarningPaise: call.hostEarningPaise,
      durationSeconds: callDurationSeconds(
        call.acceptedAt!.getTime(),
        call.endedAt!.getTime(),
      ),
      refunded,
    };
    const event = {
      type: 'call:ended' as const,
      callId: call.id,
      reason: summary.reason,
      billedMinutes: summary.billedMinutes,
      coinsCharged: summary.coinsCharged,
      hostEarningPaise: summary.hostEarningPaise,
    };
    this.realtime.toUser(call.callerId, event);
    this.realtime.toUser(call.hostId, event);
    if (refunded) {
      this.realtime.toUser(call.callerId, {
        type: 'wallet:updated',
        coinBalance: await this.balance(call.callerId),
      });
    }
    return summary;
  }

  // ---- internals ----

  private async lockCall(tx: Tx, callId: string): Promise<Call> {
    await tx.$queryRaw`SELECT id FROM "Call" WHERE id = ${callId}::uuid FOR UPDATE`;
    const c = await tx.call.findUnique({ where: { id: callId } });
    if (!c) throw new AppError('NOT_FOUND', 'Call not found.');
    return c;
  }

  private async lockWallet(tx: Tx, userId: string): Promise<number> {
    const rows = await tx.$queryRaw<{ coinBalance: number }[]>`
      SELECT "coinBalance" FROM "Wallet" WHERE "userId" = ${userId}::uuid FOR UPDATE`;
    return rows[0]?.coinBalance ?? 0;
  }

  private async chargeMinute(
    tx: Tx,
    c: Call,
    minuteIndex: number,
  ): Promise<void> {
    await tx.ledgerEntry.create({
      data: {
        userId: c.callerId,
        type: 'CALL_CHARGE',
        coins: -c.coinsPerMinute,
        callId: c.id,
        minuteIndex,
      },
    });
    await tx.wallet.update({
      where: { userId: c.callerId },
      data: { coinBalance: { decrement: c.coinsPerMinute } },
    });
    await tx.ledgerEntry.create({
      data: {
        userId: c.hostId,
        type: 'CALL_EARNING',
        paise: c.hostPaisePerMinute,
        callId: c.id,
        minuteIndex,
      },
    });
    await tx.wallet.upsert({
      where: { userId: c.hostId },
      create: { userId: c.hostId, earningsPaise: c.hostPaisePerMinute },
      update: { earningsPaise: { increment: c.hostPaisePerMinute } },
    });
  }

  private async refundMinute(
    tx: Tx,
    c: Call,
    minuteIndex: number,
  ): Promise<void> {
    await tx.ledgerEntry.create({
      data: {
        userId: c.callerId,
        type: 'REFUND',
        coins: c.coinsPerMinute,
        callId: c.id,
        minuteIndex,
        note: 'Short call refund',
      },
    });
    await tx.wallet.update({
      where: { userId: c.callerId },
      data: { coinBalance: { increment: c.coinsPerMinute } },
    });
    // Reverse the host's earning for that minute, never below zero.
    const hostRows = await tx.$queryRaw<{ earningsPaise: number }[]>`
      SELECT "earningsPaise" FROM "Wallet" WHERE "userId" = ${c.hostId}::uuid FOR UPDATE`;
    const take = Math.min(
      hostRows[0]?.earningsPaise ?? 0,
      c.hostPaisePerMinute,
    );
    await tx.ledgerEntry.create({
      data: {
        userId: c.hostId,
        type: 'ADJUSTMENT',
        paise: -take,
        callId: c.id,
        minuteIndex,
        note: 'Short call: first minute reversed',
      },
    });
    if (take > 0) {
      await tx.wallet.update({
        where: { userId: c.hostId },
        data: { earningsPaise: { decrement: take } },
      });
    }
  }

  private async emitCharged(call: Call, minute: number): Promise<void> {
    const [callerBal, hostWallet] = await Promise.all([
      this.balance(call.callerId),
      this.prisma.wallet.findUnique({
        where: { userId: call.hostId },
        select: { earningsPaise: true },
      }),
    ]);
    this.realtime.toUser(call.callerId, {
      type: 'call:charged',
      callId: call.id,
      minute,
      coinBalance: callerBal,
    });
    this.realtime.toUser(call.hostId, {
      type: 'earnings:updated',
      earningsPaise: hostWallet?.earningsPaise ?? 0,
    });
  }
}

export function isUniqueViolation(err: unknown): boolean {
  return (
    typeof err === 'object' &&
    err !== null &&
    (err as { code?: string }).code === 'P2002'
  );
}
