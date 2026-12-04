import { Inject, Injectable, Logger } from '@nestjs/common';
import type { LedgerType, Prisma } from '@prisma/client';
import { AppError } from '../common/errors';
import { PrismaService } from '../prisma/prisma.service';
import { RealtimeService } from '../realtime/realtime.service';
import { isUniqueViolation } from '../billing/billing.service';
import {
  IAP_VERIFIER,
  type IapVerifier,
  type PurchaseProof,
} from './iap.verifiers';
import { PricingService } from './pricing.service';

type Tx = Prisma.TransactionClient;

export interface PurchaseResult {
  purchaseId: string;
  coinsAdded: number;
  coinBalance: number;
  alreadyCredited: boolean;
}

@Injectable()
export class WalletService {
  private readonly logger = new Logger('Wallet');

  constructor(
    private readonly prisma: PrismaService,
    private readonly pricing: PricingService,
    private readonly realtime: RealtimeService,
    @Inject(IAP_VERIFIER) private readonly iap: IapVerifier,
  ) {}

  async summary(userId: string) {
    const [wallet, packs, prices] = await Promise.all([
      this.prisma.wallet.upsert({
        where: { userId },
        create: { userId },
        update: {},
      }),
      this.pricing.packs(),
      this.pricing.current(),
    ]);
    return {
      coinBalance: wallet.coinBalance,
      earningsPaise: wallet.earningsPaise,
      audioCoinsPerMinute: prices.audioCoinsPerMinute,
      videoCoinsPerMinute: prices.videoCoinsPerMinute,
      packs: packs.map((p) => ({
        id: p.id,
        name: p.name,
        coins: p.coins,
        pricePaise: p.pricePaise,
        appleProductId: p.appleProductId,
        googleProductId: p.googleProductId,
        highlighted: p.highlighted,
      })),
    };
  }

  async history(userId: string, cursor?: string, limit = 30) {
    const take = Math.min(Math.max(limit, 1), 100);
    const rows = await this.prisma.ledgerEntry.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
      take: take + 1,
      ...(cursor ? { cursor: { id: cursor }, skip: 1 } : {}),
    });
    return {
      items: rows.slice(0, take).map((r) => ({
        id: r.id,
        type: r.type,
        coins: r.coins,
        paise: r.paise,
        callId: r.callId,
        note: r.note,
        createdAt: r.createdAt,
      })),
      nextCursor: rows.length > take ? rows[take - 1].id : null,
    };
  }

  /**
   * Verify a store purchase on the server and credit coins exactly once.
   * The (store, transactionId) pair is unique, so a retried request returns
   * the existing credit instead of adding coins twice.
   */
  async redeemPurchase(
    userId: string,
    proof: PurchaseProof,
  ): Promise<PurchaseResult> {
    const pack = await this.prisma.coinPack.findFirst({
      where:
        proof.store === 'APPLE'
          ? { appleProductId: proof.productId }
          : { googleProductId: proof.productId },
    });
    if (!pack || !pack.active)
      throw new AppError(
        'PURCHASE_INVALID',
        'This coin pack is not available.',
      );

    const verified = await this.iap.verify(proof);

    const existing = await this.prisma.coinPurchase.findUnique({
      where: {
        store_transactionId: {
          store: verified.store,
          transactionId: verified.transactionId,
        },
      },
    });
    if (existing) {
      if (existing.userId !== userId) {
        throw new AppError(
          'PURCHASE_ALREADY_CREDITED',
          'This purchase was already used on another account.',
        );
      }
      return {
        purchaseId: existing.id,
        coinsAdded: 0,
        coinBalance: await this.coinBalance(userId),
        alreadyCredited: true,
      };
    }

    let purchaseId: string;
    try {
      purchaseId = await this.prisma.$transaction(async (tx) => {
        const p = await tx.coinPurchase.create({
          data: {
            userId,
            store: verified.store,
            productId: verified.productId,
            transactionId: verified.transactionId,
            originalTransactionId: verified.originalTransactionId,
            coins: pack.coins,
            pricePaise: pack.pricePaise,
            rawPayload: verified.raw as Prisma.InputJsonValue,
          },
        });
        await this.credit(tx, userId, 'PURCHASE', {
          coins: pack.coins,
          purchaseId: p.id,
          note: pack.name,
        });
        return p.id;
      });
    } catch (err) {
      if (isUniqueViolation(err)) return this.redeemPurchase(userId, proof); // lost a race with a retry
      throw err;
    }

    if (this.iap.consume) {
      await this.iap
        .consume(verified, proof.proof)
        .catch((err: unknown) =>
          this.logger.error(
            { err, purchaseId },
            'consume failed; will need manual consume',
          ),
        );
    }
    const coinBalance = await this.coinBalance(userId);
    this.realtime.toUser(userId, { type: 'wallet:updated', coinBalance });
    return {
      purchaseId,
      coinsAdded: pack.coins,
      coinBalance,
      alreadyCredited: false,
    };
  }

  /** A store refunded a purchase: take the coins back, as far as the balance allows. */
  async reversePurchase(
    store: 'APPLE' | 'GOOGLE',
    transactionId: string,
  ): Promise<boolean> {
    const purchase = await this.prisma.coinPurchase.findUnique({
      where: { store_transactionId: { store, transactionId } },
    });
    if (!purchase || purchase.status === 'REFUNDED') return false;
    await this.prisma.$transaction(async (tx) => {
      const rows = await tx.$queryRaw<{ coinBalance: number }[]>`
        SELECT "coinBalance" FROM "Wallet" WHERE "userId" = ${purchase.userId}::uuid FOR UPDATE`;
      const take = Math.min(rows[0]?.coinBalance ?? 0, purchase.coins);
      await tx.coinPurchase.update({
        where: { id: purchase.id },
        data: { status: 'REFUNDED', refundedAt: new Date() },
      });
      await tx.ledgerEntry.create({
        data: {
          userId: purchase.userId,
          type: 'PURCHASE_REVERSAL',
          coins: -take,
          purchaseId: purchase.id,
          note:
            take < purchase.coins
              ? `Store refund; ${purchase.coins - take} coins already spent`
              : 'Store refund',
        },
      });
      if (take > 0) {
        await tx.wallet.update({
          where: { userId: purchase.userId },
          data: { coinBalance: { decrement: take } },
        });
      }
    });
    this.realtime.toUser(purchase.userId, {
      type: 'wallet:updated',
      coinBalance: await this.coinBalance(purchase.userId),
    });
    return true;
  }

  async handleAppleNotification(signedPayload: string): Promise<void> {
    if (!this.iap.decodeAppleNotification) return;
    const n = await this.iap.decodeAppleNotification(signedPayload);
    if ((n.type === 'REFUND' || n.type === 'REVOKE') && n.transactionId) {
      await this.reversePurchase('APPLE', n.transactionId);
    }
  }

  /** Google RTDN voided purchase notification (via Pub/Sub push). */
  async handleGoogleVoided(orderId: string): Promise<void> {
    await this.reversePurchase('GOOGLE', orderId);
  }

  /** Admin adjustments and bonuses. Never lets a balance go negative. */
  async adjust(
    userId: string,
    type: Extract<LedgerType, 'ADJUSTMENT' | 'WELCOME_BONUS' | 'REFUND'>,
    amount: { coins?: number; paise?: number },
    note: string,
    createdBy?: string,
  ): Promise<{ coinBalance: number; earningsPaise: number }> {
    const wallet = await this.prisma.$transaction(async (tx) => {
      const rows = await tx.$queryRaw<
        { coinBalance: number; earningsPaise: number }[]
      >`
        SELECT "coinBalance", "earningsPaise" FROM "Wallet" WHERE "userId" = ${userId}::uuid FOR UPDATE`;
      const w = rows[0] ?? { coinBalance: 0, earningsPaise: 0 };
      if (
        w.coinBalance + (amount.coins ?? 0) < 0 ||
        w.earningsPaise + (amount.paise ?? 0) < 0
      ) {
        throw new AppError(
          'VALIDATION_FAILED',
          'This adjustment would make the balance negative.',
        );
      }
      await this.credit(tx, userId, type, {
        coins: amount.coins,
        paise: amount.paise,
        note,
        createdBy,
      });
      return tx.wallet.findUniqueOrThrow({ where: { userId } });
    });
    this.realtime.toUser(userId, {
      type: 'wallet:updated',
      coinBalance: wallet.coinBalance,
    });
    return {
      coinBalance: wallet.coinBalance,
      earningsPaise: wallet.earningsPaise,
    };
  }

  async coinBalance(userId: string): Promise<number> {
    const w = await this.prisma.wallet.findUnique({
      where: { userId },
      select: { coinBalance: true },
    });
    return w?.coinBalance ?? 0;
  }

  /** Write a ledger row and move the cached balance in the same transaction. */
  async credit(
    tx: Tx,
    userId: string,
    type: LedgerType,
    e: {
      coins?: number;
      paise?: number;
      purchaseId?: string;
      payoutId?: string;
      note?: string;
      createdBy?: string;
    },
  ): Promise<void> {
    await tx.ledgerEntry.create({
      data: {
        userId,
        type,
        coins: e.coins ?? 0,
        paise: e.paise ?? 0,
        purchaseId: e.purchaseId,
        payoutId: e.payoutId,
        note: e.note,
        createdBy: e.createdBy,
      },
    });
    await tx.wallet.upsert({
      where: { userId },
      create: {
        userId,
        coinBalance: e.coins ?? 0,
        earningsPaise: e.paise ?? 0,
      },
      update: {
        coinBalance: { increment: e.coins ?? 0 },
        earningsPaise: { increment: e.paise ?? 0 },
      },
    });
  }
}
