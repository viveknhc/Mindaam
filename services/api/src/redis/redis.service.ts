import { Inject, Injectable, OnModuleDestroy } from '@nestjs/common';
import Redis from 'ioredis';
import { ENV } from '../config/config.module';
import type { Env } from '../config/env';

/**
 * Thin wrapper around one shared ioredis connection. Keys are namespaced
 * with `mindaam:` so a shared Redis instance is safe.
 */
@Injectable()
export class RedisService implements OnModuleDestroy {
  readonly client: Redis;
  private readonly prefix = 'mindaam:';

  constructor(@Inject(ENV) env: Env) {
    this.client = new Redis(env.REDIS_URL, {
      lazyConnect: false,
      maxRetriesPerRequest: 3,
      keyPrefix: this.prefix,
    });
  }

  async ping(): Promise<boolean> {
    try {
      return (await this.client.ping()) === 'PONG';
    } catch {
      return false;
    }
  }

  /**
   * Fixed-window rate limit. Returns true when the call is allowed.
   */
  async allow(
    key: string,
    limit: number,
    windowSeconds: number,
  ): Promise<boolean> {
    const k = `rl:${key}`;
    const count = await this.client.incr(k);
    if (count === 1) await this.client.expire(k, windowSeconds);
    return count <= limit;
  }

  /**
   * Best-effort distributed lock using SET NX PX. Returns a release
   * function, or null when someone else holds the lock.
   */
  async lock(
    key: string,
    ttlMs: number,
  ): Promise<(() => Promise<void>) | null> {
    const token = `${process.pid}-${Date.now()}-${Math.random()}`;
    const ok = await this.client.set(`lock:${key}`, token, 'PX', ttlMs, 'NX');
    if (ok !== 'OK') return null;
    return async () => {
      const current = await this.client.get(`lock:${key}`);
      if (current === token) await this.client.del(`lock:${key}`);
    };
  }

  onModuleDestroy(): void {
    this.client.disconnect();
  }
}
