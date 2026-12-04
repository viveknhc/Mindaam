import {
  Inject,
  Injectable,
  Logger,
  OnApplicationBootstrap,
  OnApplicationShutdown,
} from '@nestjs/common';
import { BillingService } from '../billing/billing.service';
import { CallsService } from '../calls/calls.service';
import { ENV } from '../config/config.module';
import type { Env } from '../config/env';
import { PayoutsService } from '../payouts/payouts.service';
import { PresenceService } from '../presence/presence.service';
import { RedisService } from '../redis/redis.service';

/**
 * One loop every BILLING_TICK_INTERVAL_MS. A Redis lock makes sure only one
 * API instance runs it at a time, so scaling to several servers is safe.
 */
@Injectable()
export class JobsService
  implements OnApplicationBootstrap, OnApplicationShutdown
{
  private readonly logger = new Logger('Jobs');
  private timer?: NodeJS.Timeout;
  private running = false;

  constructor(
    private readonly billing: BillingService,
    private readonly calls: CallsService,
    private readonly presence: PresenceService,
    private readonly payouts: PayoutsService,
    private readonly redis: RedisService,
    @Inject(ENV) private readonly env: Env,
  ) {}

  onApplicationBootstrap(): void {
    if (!this.env.BILLING_ENABLED) return;
    this.timer = setInterval(
      () => void this.runOnce(),
      this.env.BILLING_TICK_INTERVAL_MS,
    );
  }

  onApplicationShutdown(): void {
    if (this.timer) clearInterval(this.timer);
  }

  async runOnce(now = Date.now()): Promise<{ ran: boolean }> {
    if (this.running) return { ran: false };
    const release = await this.redis.lock(
      'jobs:tick',
      Math.max(this.env.BILLING_TICK_INTERVAL_MS * 2, 10_000),
    );
    if (!release) return { ran: false };
    this.running = true;
    try {
      await this.step('billing', () => this.billing.tickAll(now));
      await this.step('ring-timeout', () => this.calls.expireRinging(now));
      await this.step('presence-sweep', () => this.presence.sweepStale(now));
      await this.step('online-bonus', () =>
        this.payouts.settleOnlineSessions(),
      );
      return { ran: true };
    } finally {
      this.running = false;
      await release();
    }
  }

  private async step(name: string, fn: () => Promise<unknown>): Promise<void> {
    try {
      await fn();
    } catch (err) {
      this.logger.error({ err, job: name }, 'job step failed');
    }
  }
}
