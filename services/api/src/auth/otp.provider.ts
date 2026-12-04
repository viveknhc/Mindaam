import { Inject, Injectable, Logger } from '@nestjs/common';
import { ENV } from '../config/config.module';
import type { Env } from '../config/env';

export const OTP_SENDER = Symbol('OTP_SENDER');

export type OtpChannel = 'sms' | 'email';

export interface OtpSender {
  send(channel: OtpChannel, destination: string, code: string): Promise<void>;
}

/** Development / test sender: writes the code to the log. Never used in production. */
@Injectable()
export class ConsoleOtpSender implements OtpSender {
  private readonly logger = new Logger('OTP');
  /** Last code per destination, readable by tests and Playwright E2E in non-production. */
  static readonly lastCodes = new Map<string, string>();

  send(channel: OtpChannel, destination: string, code: string): Promise<void> {
    ConsoleOtpSender.lastCodes.set(destination, code);
    this.logger.log(`[${channel}] code for ${destination}: ${code}`);
    return Promise.resolve();
  }
}

/** MSG91 SMS OTP (India). Email OTP still goes through the console sender until SES is wired. */
@Injectable()
export class Msg91OtpSender implements OtpSender {
  private readonly logger = new Logger('OTP');

  constructor(@Inject(ENV) private readonly env: Env) {}

  async send(
    channel: OtpChannel,
    destination: string,
    code: string,
  ): Promise<void> {
    if (channel === 'email') {
      this.logger.warn(
        `Email OTP provider not configured; code for ${destination} not sent`,
      );
      return;
    }
    const res = await fetch('https://control.msg91.com/api/v5/otp', {
      method: 'POST',
      headers: {
        'content-type': 'application/json',
        authkey: this.env.MSG91_AUTH_KEY ?? '',
      },
      body: JSON.stringify({
        template_id: this.env.MSG91_TEMPLATE_ID,
        mobile: destination.replace(/^\+/, ''),
        otp: code,
      }),
    });
    if (!res.ok) {
      throw new Error(`MSG91 returned ${res.status}`);
    }
  }
}
