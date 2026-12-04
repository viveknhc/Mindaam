import { Inject, Injectable, Logger } from '@nestjs/common';
import type { PayoutMethod, PayoutRequest } from '@prisma/client';
import { AppError } from '../common/errors';
import { encryptPii, decryptPii, last4 } from '../common/crypto';
import { ENV } from '../config/config.module';
import type { Env } from '../config/env';
import { PushService } from '../notifications/push.service';
import { PrismaService } from '../prisma/prisma.service';
import { RealtimeService } from '../realtime/realtime.service';
import { PricingService } from '../wallet/pricing.service';
import { WalletService } from '../wallet/wallet.service';
import {
  formatRupees,
  onlineBonusPaise,
  startOfIstDay,
  startOfIstWeek,
  tdsPaise,
} from './earnings.rules';

export interface PayoutAccountInput {
  method: PayoutMethod;
  upiId?: string;
  accountName?: string;
  accountNumber?: string;
  ifsc?: string;
  pan: string;
}

export const PAYOUT_PROVIDER = Symbol('PAYOUT_PROVIDER');

export interface PayoutProvider {
  /** Start a transfer. Returns the provider reference, or null for manual processing. */
  send(
    p: PayoutRequest,
    destination: {
      method: PayoutMethod;
      upiId?: string;
      accountNumber?: string;
      ifsc?: string;
      name?: string;
    },
  ): Promise<string | null>;
}

/** Ops team transfers money by hand and marks the request paid in the admin panel. */
@Injectable()
export class ManualPayoutProvider implements PayoutProvider {
  send(): Promise<string | null> {
    return Promise.resolve(null);
  }
}

/** RazorpayX Payouts API (composite payout to a fund account). */
@Injectable()
export class RazorpayXPayoutProvider implements PayoutProvider {
  constructor(@Inject(ENV) private readonly env: Env) {}

  async send(
    p: PayoutRequest,
    d: {
      method: PayoutMethod;
      upiId?: string;
      accountNumber?: string;
      ifsc?: string;
      name?: string;
    },
  ): Promise<string> {
    const auth = Buffer.from(
      `${this.env.RAZORPAYX_KEY_ID}:${this.env.RAZORPAYX_KEY_SECRET}`,
    ).toString('base64');
    const fund_account =
      d.method === 'UPI'
        ? {
            account_type: 'vpa',
            vpa: { address: d.upiId },
            contact: {
              name: d.name ?? 'Mindaam host',
              type: 'vendor',
              reference_id: p.hostId,
            },
          }
        : {
            account_type: 'bank_account',
            bank_account: {
              name: d.name,
              ifsc: d.ifsc,
              account_number: d.accountNumber,
            },
            contact: {
              name: d.name ?? 'Mindaam host',
              type: 'vendor',
              reference_id: p.hostId,
            },
          };
    const res = await fetch('https://api.razorpay.com/v1/payouts', {
      method: 'POST',
      headers: {
        authorization: `Basic ${auth}`,
        'content-type': 'application/json',
        'X-Payout-Idempotency': p.id,
      },
      body: JSON.stringify({
        account_number: this.env.RAZORPAYX_ACCOUNT_NUMBER,
        amount: p.netPaise,
        currency: 'INR',
        mode: d.method === 'UPI' ? 'UPI' : 'IMPS',
        purpose: 'payout',
        fund_account,
        queue_if_low_balance: true,
        reference_id: p.id,
      }),
    });
    if (!res.ok) throw new Error(`RazorpayX returned ${res.status}`);
    const json = (await res.json()) as { id: string };
    return json.id;
  }
}

@Injectable()
export class PayoutsService {
  private readonly logger = new Logger('Payouts');

  constructor(
    private readonly prisma: PrismaService,
    private readonly pricing: PricingService,
    private readonly wallet: WalletService,
    private readonly realtime: RealtimeService,
    private readonly push: PushService,
    @Inject(PAYOUT_PROVIDER) private readonly provider: PayoutProvider,
    @Inject(ENV) private readonly env: Env,
  ) {}

  /** Earnings screen: today, this week, online time today, recent calls. */
  async earnings(hostId: string, now = new Date()) {
    const today = startOfIstDay(now);
    const week = startOfIstWeek(now);
    const [wallet, todaySum, weekSum, sessions, calls, prices] =
      await Promise.all([
        this.prisma.wallet.findUnique({ where: { userId: hostId } }),
        this.prisma.ledgerEntry.aggregate({
          where: {
            userId: hostId,
            type: { in: ['CALL_EARNING', 'ONLINE_BONUS', 'ADJUSTMENT'] },
            createdAt: { gte: today },
          },
          _sum: { paise: true },
        }),
        this.prisma.ledgerEntry.aggregate({
          where: {
            userId: hostId,
            type: { in: ['CALL_EARNING', 'ONLINE_BONUS', 'ADJUSTMENT'] },
            createdAt: { gte: week },
          },
          _sum: { paise: true },
        }),
        this.prisma.onlineSession.findMany({
          where: {
            hostId,
            OR: [{ offlineAt: null }, { offlineAt: { gte: today } }],
          },
        }),
        this.prisma.call.findMany({
          where: { hostId, status: 'ENDED', endedAt: { gte: week } },
          orderBy: { endedAt: 'desc' },
          take: 50,
          include: { caller: { select: { name: true } } },
        }),
        this.pricing.current(),
      ]);
    const onlineSecondsToday = sessions.reduce((sum, s) => {
      const start = Math.max(s.onlineAt.getTime(), today.getTime());
      const end = (s.offlineAt ?? now).getTime();
      return sum + Math.max(0, Math.round((end - start) / 1000));
    }, 0);
    return {
      availablePaise: wallet?.earningsPaise ?? 0,
      todayPaise: todaySum._sum.paise ?? 0,
      weekPaise: weekSum._sum.paise ?? 0,
      onlineSecondsToday,
      minWithdrawalPaise: prices.minWithdrawalPaise,
      rates: {
        audioPaisePerMinute: prices.hostAudioPaisePerMinute,
        videoPaisePerMinute: prices.hostVideoPaisePerMinute,
        onlineBonusPaisePerHour: prices.onlineBonusPaisePerHour,
        onlineBonusMinAnswerRate: prices.onlineBonusMinAnswerRate,
      },
      calls: calls.map((c) => ({
        id: c.id,
        type: c.type,
        callerName: c.caller.name,
        endedAt: c.endedAt,
        durationSeconds:
          c.acceptedAt && c.endedAt
            ? Math.round((c.endedAt.getTime() - c.acceptedAt.getTime()) / 1000)
            : 0,
        earningPaise: c.hostEarningPaise,
      })),
    };
  }

  /** Scheduler: credit the online-time bonus for every closed, unsettled session. */
  async settleOnlineSessions(): Promise<number> {
    const prices = await this.pricing.current();
    const sessions = await this.prisma.onlineSession.findMany({
      where: { offlineAt: { not: null }, settledAt: null },
      take: 200,
    });
    for (const s of sessions) {
      const bonus = onlineBonusPaise({
        onlineMs: s.offlineAt!.getTime() - s.onlineAt.getTime(),
        callsOffered: s.callsOffered,
        callsAnswered: s.callsAnswered,
        bonusPaisePerHour: prices.onlineBonusPaisePerHour,
        minAnswerRate: prices.onlineBonusMinAnswerRate,
      });
      await this.prisma.$transaction(async (tx) => {
        const claimed = await tx.onlineSession.updateMany({
          where: { id: s.id, settledAt: null },
          data: { settledAt: new Date(), bonusPaise: bonus },
        });
        if (claimed.count === 0 || bonus === 0) return;
        await this.wallet.credit(tx, s.hostId, 'ONLINE_BONUS', {
          paise: bonus,
          note: `Online bonus for session ${s.id}`,
        });
      });
      if (bonus > 0) {
        const w = await this.prisma.wallet.findUnique({
          where: { userId: s.hostId },
        });
        this.realtime.toUser(s.hostId, {
          type: 'earnings:updated',
          earningsPaise: w?.earningsPaise ?? 0,
        });
      }
    }
    return sessions.length;
  }

  async account(hostId: string) {
    const a = await this.prisma.payoutAccount.findUnique({
      where: { userId: hostId },
    });
    if (!a) return null;
    return {
      method: a.method,
      upiId: a.upiId,
      accountName: a.accountName,
      accountNumberLast4: a.accountNumberLast4,
      ifsc: a.ifsc,
      panLast4: a.panLast4,
      verified: a.verified,
    };
  }

  async saveAccount(hostId: string, input: PayoutAccountInput) {
    const user = await this.prisma.user.findUnique({
      where: { id: hostId },
      select: { gender: true },
    });
    if (user?.gender !== 'FEMALE')
      throw new AppError('NOT_A_HOST', 'Only hosts can add a payout account.');
    const key = this.env.PII_ENCRYPTION_KEY;
    const data = {
      method: input.method,
      upiId: input.method === 'UPI' ? input.upiId : null,
      accountName: input.accountName ?? null,
      accountNumberLast4: input.accountNumber
        ? last4(input.accountNumber)
        : null,
      accountNumberEnc: input.accountNumber
        ? encryptPii(input.accountNumber, key)
        : null,
      ifsc: input.method === 'BANK' ? input.ifsc?.toUpperCase() : null,
      panLast4: last4(input.pan),
      panEnc: encryptPii(input.pan.toUpperCase(), key),
      verified: false,
    };
    await this.prisma.payoutAccount.upsert({
      where: { userId: hostId },
      create: { userId: hostId, ...data },
      update: data,
    });
    return this.account(hostId);
  }

  async list(hostId: string) {
    return this.prisma.payoutRequest.findMany({
      where: { hostId },
      orderBy: { createdAt: 'desc' },
      take: 50,
      select: {
        id: true,
        amountPaise: true,
        tdsPaise: true,
        netPaise: true,
        method: true,
        destination: true,
        status: true,
        failureReason: true,
        createdAt: true,
        processedAt: true,
      },
    });
  }

  /** Host asks to withdraw. The amount leaves her earnings now and comes back if the payout fails. */
  async request(hostId: string, amountPaise: number) {
    const [prices, account] = await Promise.all([
      this.pricing.current(),
      this.prisma.payoutAccount.findUnique({ where: { userId: hostId } }),
    ]);
    if (!account)
      throw new AppError(
        'PAYOUT_ACCOUNT_MISSING',
        'Add your UPI or bank details first.',
      );
    if (amountPaise < prices.minWithdrawalPaise) {
      throw new AppError(
        'BELOW_MIN_WITHDRAWAL',
        `The minimum withdrawal is ₹${formatRupees(prices.minWithdrawalPaise)}.`,
      );
    }
    const pending = await this.prisma.payoutRequest.count({
      where: {
        hostId,
        status: { in: ['REQUESTED', 'APPROVED', 'PROCESSING'] },
      },
    });
    if (pending)
      throw new AppError(
        'PAYOUT_PENDING',
        'You already have a withdrawal in progress.',
      );

    const tds = tdsPaise(amountPaise, prices.tdsPercent);
    const destination =
      account.method === 'UPI'
        ? (account.upiId ?? '')
        : `${account.ifsc} ••••${account.accountNumberLast4 ?? ''}`;

    const payout = await this.prisma.$transaction(async (tx) => {
      const rows = await tx.$queryRaw<{ earningsPaise: number }[]>`
        SELECT "earningsPaise" FROM "Wallet" WHERE "userId" = ${hostId}::uuid FOR UPDATE`;
      if ((rows[0]?.earningsPaise ?? 0) < amountPaise) {
        throw new AppError(
          'INSUFFICIENT_EARNINGS',
          'You cannot withdraw more than your available earnings.',
        );
      }
      const p = await tx.payoutRequest.create({
        data: {
          hostId,
          amountPaise,
          tdsPaise: tds,
          netPaise: amountPaise - tds,
          method: account.method,
          destination,
        },
      });
      await this.wallet.credit(tx, hostId, 'PAYOUT', {
        paise: -amountPaise,
        payoutId: p.id,
        note: 'Withdrawal request',
      });
      return p;
    });
    const w = await this.prisma.wallet.findUnique({
      where: { userId: hostId },
    });
    this.realtime.toUser(hostId, {
      type: 'earnings:updated',
      earningsPaise: w?.earningsPaise ?? 0,
    });
    return payout;
  }

  // ---- admin side ----

  async adminList(status?: PayoutRequest['status']) {
    return this.prisma.payoutRequest.findMany({
      where: status ? { status } : {},
      orderBy: { createdAt: 'asc' },
      take: 200,
      include: { host: { select: { id: true, name: true, phone: true } } },
    });
  }

  async approve(payoutId: string, adminId: string): Promise<PayoutRequest> {
    const p = await this.prisma.payoutRequest.findUnique({
      where: { id: payoutId },
    });
    if (!p || p.status !== 'REQUESTED')
      throw new AppError(
        'CONFLICT',
        'This withdrawal is not waiting for approval.',
      );
    const account = await this.prisma.payoutAccount.findUnique({
      where: { userId: p.hostId },
    });
    if (!account)
      throw new AppError(
        'PAYOUT_ACCOUNT_MISSING',
        'The host has no payout account.',
      );
    let providerRef: string | null = null;
    try {
      providerRef = await this.provider.send(p, {
        method: account.method,
        upiId: account.upiId ?? undefined,
        accountNumber: account.accountNumberEnc
          ? decryptPii(account.accountNumberEnc, this.env.PII_ENCRYPTION_KEY)
          : undefined,
        ifsc: account.ifsc ?? undefined,
        name: account.accountName ?? undefined,
      });
    } catch (err) {
      this.logger.error({ err, payoutId }, 'payout provider failed');
      return this.fail(
        payoutId,
        adminId,
        'Payment provider error. Try again later.',
      );
    }
    const updated = await this.prisma.payoutRequest.update({
      where: { id: payoutId },
      data: {
        status: providerRef ? 'PROCESSING' : 'APPROVED',
        providerRef,
        reviewedBy: adminId,
      },
    });
    await this.push.payoutUpdate(
      p.hostId,
      updated.status,
      formatRupees(p.netPaise),
    );
    return updated;
  }

  async markPaid(
    payoutId: string,
    adminId: string,
    reference: string,
  ): Promise<PayoutRequest> {
    const p = await this.prisma.payoutRequest.findUnique({
      where: { id: payoutId },
    });
    if (!p || !['APPROVED', 'PROCESSING'].includes(p.status)) {
      throw new AppError(
        'CONFLICT',
        'Only approved withdrawals can be marked paid.',
      );
    }
    const updated = await this.prisma.payoutRequest.update({
      where: { id: payoutId },
      data: {
        status: 'PAID',
        providerRef: reference,
        processedAt: new Date(),
        reviewedBy: adminId,
      },
    });
    await this.push.payoutUpdate(p.hostId, 'PAID', formatRupees(p.netPaise));
    return updated;
  }

  reject(
    payoutId: string,
    adminId: string,
    reason: string,
  ): Promise<PayoutRequest> {
    return this.fail(payoutId, adminId, reason, 'REJECTED');
  }

  /** Return the money to the host's earnings and close the request. */
  async fail(
    payoutId: string,
    adminId: string | null,
    reason: string,
    status: 'REJECTED' | 'FAILED' = 'FAILED',
  ): Promise<PayoutRequest> {
    const updated = await this.prisma.$transaction(async (tx) => {
      const res = await tx.payoutRequest.updateMany({
        where: {
          id: payoutId,
          status: { in: ['REQUESTED', 'APPROVED', 'PROCESSING'] },
        },
        data: {
          status,
          failureReason: reason,
          processedAt: new Date(),
          reviewedBy: adminId,
        },
      });
      const p = await tx.payoutRequest.findUniqueOrThrow({
        where: { id: payoutId },
      });
      if (res.count === 0)
        throw new AppError('CONFLICT', 'This withdrawal is already closed.');
      await this.wallet.credit(tx, p.hostId, 'PAYOUT_REVERSAL', {
        paise: p.amountPaise,
        payoutId: p.id,
        note: reason,
      });
      return p;
    });
    await this.push.payoutUpdate(
      updated.hostId,
      status,
      formatRupees(updated.netPaise),
    );
    return updated;
  }

  /** RazorpayX webhook: payout.processed / payout.failed / payout.reversed. */
  async onProviderEvent(
    providerRef: string,
    event: string,
    reason?: string,
  ): Promise<void> {
    const p = await this.prisma.payoutRequest.findFirst({
      where: { providerRef },
    });
    if (!p) return;
    if (event === 'payout.processed' && p.status === 'PROCESSING') {
      await this.prisma.payoutRequest.update({
        where: { id: p.id },
        data: { status: 'PAID', processedAt: new Date() },
      });
      await this.push.payoutUpdate(p.hostId, 'PAID', formatRupees(p.netPaise));
    } else if (event === 'payout.failed' || event === 'payout.reversed') {
      await this.fail(p.id, null, reason ?? 'Bank transfer failed').catch(
        () => undefined,
      );
    }
  }

  csv(rows: Awaited<ReturnType<PayoutsService['adminList']>>): string {
    const esc = (v: string | number | Date | null | undefined) => {
      const s = v instanceof Date ? v.toISOString() : String(v ?? '');
      return `"${s.replace(/"/g, '""')}"`;
    };
    const header = [
      'id',
      'host_id',
      'host_name',
      'amount_inr',
      'tds_inr',
      'net_inr',
      'method',
      'destination',
      'status',
      'requested_at',
      'processed_at',
      'reference',
    ];
    const lines = rows.map((r) =>
      [
        r.id,
        r.hostId,
        r.host.name,
        r.amountPaise / 100,
        r.tdsPaise / 100,
        r.netPaise / 100,
        r.method,
        r.destination,
        r.status,
        r.createdAt.toISOString(),
        r.processedAt?.toISOString() ?? '',
        r.providerRef ?? '',
      ]
        .map(esc)
        .join(','),
    );
    return [header.join(','), ...lines].join('\n');
  }
}
