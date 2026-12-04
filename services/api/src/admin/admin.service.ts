import { Injectable } from '@nestjs/common';
import type { Prisma, ReportStatus } from '@prisma/client';
import { AppError } from '../common/errors';
import { PushService } from '../notifications/push.service';
import { startOfIstDay } from '../payouts/earnings.rules';
import { PrismaService } from '../prisma/prisma.service';
import { PresenceService } from '../presence/presence.service';
import { SafetyService } from '../safety/safety.service';
import { PricingService } from '../wallet/pricing.service';

@Injectable()
export class AuditService {
  constructor(private readonly prisma: PrismaService) {}

  log(
    adminId: string,
    action: string,
    targetType: string,
    targetId: string,
    before?: unknown,
    after?: unknown,
  ) {
    return this.prisma.auditLog.create({
      data: {
        adminId,
        action,
        targetType,
        targetId,
        before: before ?? undefined,
        after: after ?? undefined,
      },
    });
  }

  list(q: {
    targetType?: string;
    targetId?: string;
    adminId?: string;
    limit?: number;
  }) {
    return this.prisma.auditLog.findMany({
      where: {
        targetType: q.targetType,
        targetId: q.targetId,
        adminId: q.adminId,
      },
      orderBy: { createdAt: 'desc' },
      take: Math.min(q.limit ?? 100, 500),
    });
  }
}

@Injectable()
export class AdminService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly presence: PresenceService,
    private readonly pricing: PricingService,
    private readonly safety: SafetyService,
    private readonly push: PushService,
  ) {}

  async dashboard(now = new Date()) {
    const today = startOfIstDay(now);
    const [
      onlineHosts,
      liveCalls,
      purchases,
      callsToday,
      payoutsDue,
      pendingVerifications,
      openReports,
      mismatches,
    ] = await Promise.all([
      this.presence.countOnline(now.getTime()),
      this.prisma.call.count({ where: { status: 'LIVE' } }),
      this.prisma.coinPurchase.aggregate({
        where: { createdAt: { gte: today }, status: 'CREDITED' },
        _sum: { pricePaise: true, coins: true },
        _count: true,
      }),
      this.prisma.call.aggregate({
        where: { status: 'ENDED', endedAt: { gte: today } },
        _sum: {
          billedMinutes: true,
          coinsCharged: true,
          hostEarningPaise: true,
        },
        _count: true,
      }),
      this.prisma.payoutRequest.aggregate({
        where: { status: { in: ['REQUESTED', 'APPROVED', 'PROCESSING'] } },
        _sum: { netPaise: true },
        _count: true,
      }),
      this.prisma.hostProfile.count({
        where: { verificationStatus: 'PENDING' },
      }),
      this.prisma.report.count({ where: { status: 'OPEN' } }),
      this.prisma.call.count({ where: { billingMismatch: true } }),
    ]);
    return {
      onlineHosts,
      liveCalls,
      today: {
        revenuePaise: purchases._sum.pricePaise ?? 0,
        coinsSold: purchases._sum.coins ?? 0,
        purchases: purchases._count,
        calls: callsToday._count,
        callMinutes: callsToday._sum.billedMinutes ?? 0,
        coinsSpent: callsToday._sum.coinsCharged ?? 0,
        hostEarningsPaise: callsToday._sum.hostEarningPaise ?? 0,
      },
      payoutsDue: {
        count: payoutsDue._count,
        netPaise: payoutsDue._sum.netPaise ?? 0,
      },
      pendingVerifications,
      openReports,
      billingMismatches: mismatches,
    };
  }

  async searchUsers(q: {
    query?: string;
    gender?: 'MALE' | 'FEMALE';
    status?: string;
    limit?: number;
  }) {
    const term = q.query?.trim();
    const where: Prisma.UserWhereInput = {
      ...(q.gender ? { gender: q.gender } : {}),
      ...(q.status
        ? { status: q.status as Prisma.EnumUserStatusFilter['equals'] }
        : {}),
      ...(term
        ? {
            OR: [
              { phone: { contains: term } },
              { email: { contains: term, mode: 'insensitive' } },
              { name: { contains: term, mode: 'insensitive' } },
              ...(/^[0-9a-f-]{36}$/i.test(term) ? [{ id: term }] : []),
            ],
          }
        : {}),
    };
    const users = await this.prisma.user.findMany({
      where,
      orderBy: { createdAt: 'desc' },
      take: Math.min(q.limit ?? 50, 200),
      include: { wallet: true, host: { select: { verificationStatus: true } } },
    });
    return users.map((u) => ({
      id: u.id,
      name: u.name,
      phone: u.phone,
      email: u.email,
      gender: u.gender,
      status: u.status,
      coinBalance: u.wallet?.coinBalance ?? 0,
      earningsPaise: u.wallet?.earningsPaise ?? 0,
      verificationStatus: u.host?.verificationStatus ?? null,
      createdAt: u.createdAt,
    }));
  }

  async userDetail(id: string) {
    const u = await this.prisma.user.findUnique({
      where: { id },
      include: {
        wallet: true,
        host: true,
        payoutAccount: {
          select: {
            method: true,
            upiId: true,
            accountNumberLast4: true,
            ifsc: true,
            panLast4: true,
          },
        },
      },
    });
    if (!u) throw new AppError('NOT_FOUND', 'User not found.');
    const [calls, ledger, reports] = await Promise.all([
      this.prisma.call.findMany({
        where: { OR: [{ callerId: id }, { hostId: id }] },
        orderBy: { createdAt: 'desc' },
        take: 50,
      }),
      this.prisma.ledgerEntry.findMany({
        where: { userId: id },
        orderBy: { createdAt: 'desc' },
        take: 100,
      }),
      this.prisma.report.findMany({
        where: { reportedId: id },
        orderBy: { createdAt: 'desc' },
        take: 50,
      }),
    ]);
    return {
      user: {
        id: u.id,
        name: u.name,
        phone: u.phone,
        email: u.email,
        gender: u.gender,
        status: u.status,
        suspendedReason: u.suspendedReason,
        dateOfBirth: u.dateOfBirth,
        languages: u.languages,
        createdAt: u.createdAt,
        lastSeenAt: u.lastSeenAt,
      },
      wallet: {
        coinBalance: u.wallet?.coinBalance ?? 0,
        earningsPaise: u.wallet?.earningsPaise ?? 0,
      },
      host: u.host
        ? {
            verificationStatus: u.host.verificationStatus,
            rating: u.host.ratingCount
              ? u.host.ratingSum / u.host.ratingCount
              : null,
            ratingCount: u.host.ratingCount,
            totalCallSeconds: u.host.totalCallSeconds,
            online: await this.presence.isOnline(id),
          }
        : null,
      payoutAccount: u.payoutAccount,
      calls,
      ledger,
      reports,
    };
  }

  async setStatus(
    userId: string,
    action: 'suspend' | 'block' | 'reinstate',
    reason: string,
  ) {
    const before = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { status: true },
    });
    if (!before) throw new AppError('NOT_FOUND', 'User not found.');
    if (action === 'suspend') await this.safety.suspend(userId, reason);
    else if (action === 'block') await this.safety.blockAccount(userId, reason);
    else await this.safety.reinstate(userId);
    const after = await this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
      select: { status: true },
    });
    return { before, after };
  }

  reports(status: ReportStatus = 'OPEN') {
    return this.prisma.report.findMany({
      where: { status },
      orderBy: { createdAt: 'asc' },
      take: 200,
      include: {
        reporter: { select: { id: true, name: true, gender: true } },
        reported: {
          select: { id: true, name: true, gender: true, status: true },
        },
      },
    });
  }

  async actOnReport(
    reportId: string,
    adminId: string,
    action: 'dismiss' | 'warn' | 'suspend' | 'block',
    note?: string,
  ) {
    const r = await this.prisma.report.findUnique({ where: { id: reportId } });
    if (!r) throw new AppError('NOT_FOUND', 'Report not found.');
    if (r.status !== 'OPEN')
      throw new AppError('CONFLICT', 'This report has already been handled.');
    if (action === 'suspend')
      await this.safety.suspend(
        r.reportedId,
        note ?? 'Suspended after a report',
      );
    if (action === 'block')
      await this.safety.blockAccount(
        r.reportedId,
        note ?? 'Blocked after a report',
      );
    if (action === 'warn') {
      await this.push.notify(r.reportedId, 'verification', {
        title: 'Community guidelines warning',
        body: 'We received a report about your behaviour. Repeated reports will lead to suspension.',
      });
    }
    return this.prisma.report.update({
      where: { id: reportId },
      data: {
        status: action === 'dismiss' ? 'DISMISSED' : 'ACTIONED',
        actionTaken: note ? `${action}: ${note}` : action,
        reviewedBy: adminId,
        reviewedAt: new Date(),
      },
    });
  }

  async updatePricing(adminId: string, input: Prisma.PricingConfigUpdateInput) {
    const before = await this.pricing.current();
    const after = await this.prisma.pricingConfig.update({
      where: { id: 'current' },
      data: { ...input, updatedBy: adminId },
    });
    this.pricing.invalidate();
    return { before, after };
  }

  async upsertPack(input: Prisma.CoinPackCreateInput) {
    const before = await this.prisma.coinPack.findUnique({
      where: { id: input.id },
    });
    const after = await this.prisma.coinPack.upsert({
      where: { id: input.id },
      create: input,
      update: input,
    });
    return { before, after };
  }

  /** Send an offer push to a whole audience. Returns how many people it was sent to. */
  async campaign(
    audience: 'ALL' | 'MALE' | 'FEMALE',
    title: string,
    body: string,
  ): Promise<number> {
    const users = await this.prisma.user.findMany({
      where: {
        status: 'ACTIVE',
        ...(audience === 'ALL' ? {} : { gender: audience }),
      },
      select: { id: true },
    });
    for (const u of users) await this.push.offer(u.id, title, body);
    return users.length;
  }
}
