import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { PricingService } from '../wallet/pricing.service';
import { SafetyService } from '../safety/safety.service';
import { StorageService } from '../storage/storage.service';
import { PresenceService } from './presence.service';
import { ageOn } from '../users/age';

export interface HostCard {
  id: string;
  name: string;
  age: number | null;
  languages: string[];
  bio: string | null;
  photoUrls: string[];
  rating: number | null;
  ratingCount: number;
  online: boolean;
  busy: boolean;
  audioCoinsPerMinute: number;
  videoCoinsPerMinute: number;
}

export interface HostListQuery {
  language?: string;
  cursor?: number;
  limit?: number;
}

/** Builds the "Online now" list men see. */
@Injectable()
export class HostsListService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly presence: PresenceService,
    private readonly pricing: PricingService,
    private readonly safety: SafetyService,
    private readonly storage: StorageService,
  ) {}

  async listOnline(
    viewerId: string,
    q: HostListQuery,
  ): Promise<{ items: HostCard[]; nextCursor: number | null }> {
    const limit = Math.min(Math.max(q.limit ?? 20, 1), 50);
    const offset = q.cursor ?? 0;
    const ids = await this.presence.onlineHostIds();
    const blocked = await this.safety.blockedEitherWay(viewerId);
    const candidates = ids.filter((id) => !blocked.has(id) && id !== viewerId);
    if (!candidates.length) return { items: [], nextCursor: null };

    const hosts = await this.prisma.user.findMany({
      where: {
        id: { in: candidates },
        status: 'ACTIVE',
        gender: 'FEMALE',
        host: { verificationStatus: 'APPROVED' },
        ...(q.language ? { languages: { has: q.language } } : {}),
      },
      include: { host: true },
    });
    const prices = await this.pricing.current();
    const cards: HostCard[] = [];
    for (const h of hosts) {
      cards.push(await this.toCard(h, prices, true));
    }
    // Free hosts first, then best rated.
    cards.sort(
      (a, b) =>
        Number(a.busy) - Number(b.busy) || (b.rating ?? 0) - (a.rating ?? 0),
    );
    const page = cards.slice(offset, offset + limit);
    return {
      items: page,
      nextCursor: offset + limit < cards.length ? offset + limit : null,
    };
  }

  async profile(viewerId: string, hostId: string): Promise<HostCard | null> {
    const blocked = await this.safety.blockedEitherWay(viewerId);
    if (blocked.has(hostId)) return null;
    const h = await this.prisma.user.findFirst({
      where: {
        id: hostId,
        gender: 'FEMALE',
        status: 'ACTIVE',
        host: { verificationStatus: 'APPROVED' },
      },
      include: { host: true },
    });
    if (!h) return null;
    return this.toCard(
      h,
      await this.pricing.current(),
      await this.presence.isOnline(hostId),
    );
  }

  private async toCard(
    h: {
      id: string;
      name: string | null;
      dateOfBirth: Date | null;
      languages: string[];
      bio: string | null;
      photoUrls: string[];
      host: { ratingSum: number; ratingCount: number } | null;
    },
    prices: { audioCoinsPerMinute: number; videoCoinsPerMinute: number },
    online: boolean,
  ): Promise<HostCard> {
    const busy = Boolean(await this.presence.busyCallId(h.id));
    const photoUrls = await Promise.all(
      h.photoUrls.map(async (k) =>
        k.startsWith('http') ? k : this.storage.readUrl(k),
      ),
    );
    return {
      id: h.id,
      name: h.name ?? 'Host',
      age: h.dateOfBirth ? ageOn(h.dateOfBirth) : null,
      languages: h.languages,
      bio: h.bio,
      photoUrls,
      rating:
        h.host && h.host.ratingCount > 0
          ? Math.round((h.host.ratingSum / h.host.ratingCount) * 10) / 10
          : null,
      ratingCount: h.host?.ratingCount ?? 0,
      online,
      busy,
      audioCoinsPerMinute: prices.audioCoinsPerMinute,
      videoCoinsPerMinute: prices.videoCoinsPerMinute,
    };
  }
}
