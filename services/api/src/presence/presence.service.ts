import { Injectable } from '@nestjs/common';
import { AppError } from '../common/errors';
import { PrismaService } from '../prisma/prisma.service';
import { RedisService } from '../redis/redis.service';
import { RealtimeService } from '../realtime/realtime.service';

/** A host who has not sent a heartbeat for this long is treated as offline. */
export const PRESENCE_STALE_MS = 60_000;

const ONLINE = 'presence:online';
const busyKey = (userId: string) => `presence:busy:${userId}`;
const sessionKey = (hostId: string) => `presence:session:${hostId}`;

/**
 * Who is online and who is busy, kept in Redis.
 *  - presence:online      sorted set, member = hostId, score = last heartbeat (ms)
 *  - presence:busy:<id>   callId while that user (host or caller) is in a call
 *  - presence:session:<id> the open OnlineSession row for a host
 */
@Injectable()
export class PresenceService {
  constructor(
    private readonly redis: RedisService,
    private readonly prisma: PrismaService,
    private readonly realtime: RealtimeService,
  ) {}

  async goOnline(hostId: string): Promise<void> {
    const host = await this.prisma.user.findUnique({
      where: { id: hostId },
      select: {
        gender: true,
        status: true,
        host: { select: { verificationStatus: true } },
      },
    });
    if (!host || host.gender !== 'FEMALE')
      throw new AppError('NOT_A_HOST', 'Only hosts can go online.');
    if (host.status !== 'ACTIVE')
      throw new AppError('ACCOUNT_SUSPENDED', 'Your account is not active.');
    if (host.host?.verificationStatus !== 'APPROVED') {
      throw new AppError(
        'HOST_NOT_VERIFIED',
        'Your profile must be verified before you can go online.',
      );
    }
    await this.redis.client.zadd(ONLINE, Date.now(), hostId);
    const existing = await this.redis.client.get(sessionKey(hostId));
    if (!existing) {
      const session = await this.prisma.onlineSession.create({
        data: { hostId },
      });
      await this.redis.client.set(sessionKey(hostId), session.id);
    }
    await this.broadcast(hostId);
  }

  async heartbeat(hostId: string): Promise<boolean> {
    const score = await this.redis.client.zscore(ONLINE, hostId);
    if (score === null) return false;
    await this.redis.client.zadd(ONLINE, Date.now(), hostId);
    return true;
  }

  async goOffline(hostId: string): Promise<{ sessionId: string | null }> {
    await this.redis.client.zrem(ONLINE, hostId);
    const sessionId = await this.redis.client.get(sessionKey(hostId));
    if (sessionId) {
      await this.redis.client.del(sessionKey(hostId));
      await this.prisma.onlineSession.updateMany({
        where: { id: sessionId, offlineAt: null },
        data: { offlineAt: new Date() },
      });
    }
    await this.broadcast(hostId);
    return { sessionId };
  }

  /** Used for suspensions and account deletion. */
  async forceOffline(userId: string): Promise<void> {
    if ((await this.redis.client.zscore(ONLINE, userId)) !== null) {
      await this.goOffline(userId);
    }
  }

  async isOnline(hostId: string, now = Date.now()): Promise<boolean> {
    const score = await this.redis.client.zscore(ONLINE, hostId);
    return score !== null && now - Number(score) < PRESENCE_STALE_MS;
  }

  async onlineHostIds(now = Date.now()): Promise<string[]> {
    return this.redis.client.zrangebyscore(
      ONLINE,
      now - PRESENCE_STALE_MS,
      '+inf',
    );
  }

  async countOnline(now = Date.now()): Promise<number> {
    return this.redis.client.zcount(ONLINE, now - PRESENCE_STALE_MS, '+inf');
  }

  /** Remove hosts whose heartbeats stopped; returns the ids taken offline. */
  async sweepStale(now = Date.now()): Promise<string[]> {
    const stale = await this.redis.client.zrangebyscore(
      ONLINE,
      '-inf',
      now - PRESENCE_STALE_MS,
    );
    for (const id of stale) await this.goOffline(id);
    return stale;
  }

  async busyCallId(userId: string): Promise<string | null> {
    return this.redis.client.get(busyKey(userId));
  }

  /** Atomically mark a user busy. Returns false if they already are. */
  async markBusy(
    userId: string,
    callId: string,
    ttlSeconds: number,
  ): Promise<boolean> {
    const ok = await this.redis.client.set(
      busyKey(userId),
      callId,
      'EX',
      ttlSeconds,
      'NX',
    );
    if (ok === 'OK') await this.broadcast(userId);
    return ok === 'OK';
  }

  async extendBusy(
    userId: string,
    callId: string,
    ttlSeconds: number,
  ): Promise<void> {
    await this.redis.client.set(busyKey(userId), callId, 'EX', ttlSeconds);
  }

  async clearBusy(userId: string, callId: string): Promise<void> {
    const current = await this.redis.client.get(busyKey(userId));
    if (current === callId) {
      await this.redis.client.del(busyKey(userId));
      await this.broadcast(userId);
    }
  }

  async sessionId(hostId: string): Promise<string | null> {
    return this.redis.client.get(sessionKey(hostId));
  }

  private async broadcast(userId: string): Promise<void> {
    const [online, busy] = await Promise.all([
      this.isOnline(userId),
      this.busyCallId(userId),
    ]);
    this.realtime.toCallers({
      type: 'host:status',
      hostId: userId,
      online,
      busy: Boolean(busy),
    });
  }
}
