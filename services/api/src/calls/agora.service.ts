import { createHmac, timingSafeEqual } from 'node:crypto';
import { Inject, Injectable } from '@nestjs/common';
import { RtcRole, RtcTokenBuilder } from 'agora-token';
import { ENV } from '../config/config.module';
import type { Env } from '../config/env';

export const RTC_TOKEN_TTL_SECONDS = 2 * 60 * 60;

@Injectable()
export class AgoraService {
  constructor(@Inject(ENV) private readonly env: Env) {}

  get appId(): string {
    return this.env.AGORA_APP_ID;
  }

  /** Token for one user to join one channel. The user's id is their Agora account. */
  rtcToken(channelName: string, userId: string): string {
    return RtcTokenBuilder.buildTokenWithUserAccount(
      this.env.AGORA_APP_ID,
      this.env.AGORA_APP_CERTIFICATE,
      channelName,
      userId,
      RtcRole.PUBLISHER,
      RTC_TOKEN_TTL_SECONDS,
      RTC_TOKEN_TTL_SECONDS,
    );
  }

  /** Agora Notifications sign the raw body with HMAC-SHA256 in the Agora-Signature-V2 header. */
  verifyWebhook(rawBody: string, signature: string | undefined): boolean {
    const secret = this.env.AGORA_WEBHOOK_SECRET;
    if (!secret || !signature) return false;
    const expected = createHmac('sha256', secret).update(rawBody).digest('hex');
    const a = Buffer.from(expected);
    const b = Buffer.from(signature);
    return a.length === b.length && timingSafeEqual(a, b);
  }
}
