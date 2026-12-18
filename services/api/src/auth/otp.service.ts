import { createHash, randomInt, timingSafeEqual } from 'node:crypto';
import { Inject, Injectable } from '@nestjs/common';
import { AppError } from '../common/errors';
import { ENV } from '../config/config.module';
import type { Env } from '../config/env';
import { RedisService } from '../redis/redis.service';
import { OTP_SENDER, type OtpChannel, type OtpSender } from './otp.provider';

export const OTP_TTL_SECONDS = 300;
export const OTP_MAX_ATTEMPTS = 5;
export const OTP_PER_DESTINATION_LIMIT = 3; // per 10 minutes
export const OTP_PER_IP_LIMIT = 20; // per hour

const hash = (code: string) => createHash('sha256').update(code).digest();

/**
 * Issues and checks one-time codes. Codes are stored hashed in Redis with
 * a 5-minute expiry and at most 5 wrong attempts.
 */
@Injectable()
export class OtpService {
  constructor(
    private readonly redis: RedisService,
    @Inject(OTP_SENDER) private readonly sender: OtpSender,
    @Inject(ENV) private readonly env: Env,
  ) {}

  async request(
    channel: OtpChannel,
    destination: string,
    ip: string,
  ): Promise<{ expiresIn: number }> {
    const okDest = await this.redis.allow(
      `otp:dest:${destination}`,
      OTP_PER_DESTINATION_LIMIT,
      600,
    );
    const okIp = await this.redis.allow(`otp:ip:${ip}`, OTP_PER_IP_LIMIT, 3600);
    if (!okDest || !okIp) {
      throw new AppError(
        'RATE_LIMITED',
        'Too many codes requested. Please wait a few minutes and try again.',
      );
    }
    const code =
      this.env.DEV_FIXED_OTP ??
      String(randomInt(0, 1_000_000)).padStart(6, '0');
    const key = `otp:code:${destination}`;
    await this.redis.client
      .multi()
      .hset(key, { hash: hash(code).toString('hex'), attempts: '0' })
      .expire(key, OTP_TTL_SECONDS)
      .exec();
    await this.sender.send(channel, destination, code);
    return { expiresIn: OTP_TTL_SECONDS };
  }

  async verify(destination: string, code: string): Promise<void> {
    const key = `otp:code:${destination}`;
    const stored = await this.redis.client.hgetall(key);
    if (!stored || !stored.hash) {
      throw new AppError(
        'OTP_EXPIRED',
        'This code has expired. Request a new one.',
      );
    }
    const attempts = await this.redis.client.hincrby(key, 'attempts', 1);
    if (attempts > OTP_MAX_ATTEMPTS) {
      await this.redis.client.del(key);
      throw new AppError(
        'OTP_EXPIRED',
        'Too many wrong attempts. Request a new code.',
      );
    }
    const expected = Buffer.from(stored.hash, 'hex');
    const given = hash(code);
    if (expected.length !== given.length || !timingSafeEqual(expected, given)) {
      throw new AppError(
        'OTP_INVALID',
        'That code is not correct. Check it and try again.',
      );
    }
    await this.redis.client.del(key);
  }
}
