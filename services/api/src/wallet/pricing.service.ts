import { Injectable } from '@nestjs/common';
import type { CoinPack, PricingConfig } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';

const CACHE_MS = 30_000;

/** Call prices and earning rules, editable from the admin panel. Cached briefly. */
@Injectable()
export class PricingService {
  private cached?: { at: number; value: PricingConfig };

  constructor(private readonly prisma: PrismaService) {}

  async current(): Promise<PricingConfig> {
    if (this.cached && Date.now() - this.cached.at < CACHE_MS)
      return this.cached.value;
    const value = await this.prisma.pricingConfig.upsert({
      where: { id: 'current' },
      create: { id: 'current' },
      update: {},
    });
    this.cached = { at: Date.now(), value };
    return value;
  }

  invalidate(): void {
    this.cached = undefined;
  }

  packs(includeInactive = false): Promise<CoinPack[]> {
    return this.prisma.coinPack.findMany({
      where: includeInactive ? {} : { active: true },
      orderBy: { sortOrder: 'asc' },
    });
  }
}
