import { connect } from 'node:http2';
import { Inject, Injectable, Logger } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { GoogleAuth } from 'google-auth-library';
import { ENV } from '../config/config.module';
import type { Env } from '../config/env';
import { PrismaService } from '../prisma/prisma.service';

export interface PushMessage {
  title: string;
  body: string;
  data?: Record<string, string>;
}

type PrefKey = 'missedCalls' | 'payouts' | 'offers' | 'verification';

/**
 * Sends notifications.
 *  - Incoming calls on iPhone: APNs VoIP push (PushKit), which the app must
 *    report to CallKit straight away.
 *  - Incoming calls on Android: FCM high-priority data message, which the app
 *    turns into a full-screen incoming-call notification.
 *  - Everything else: FCM notification to both platforms.
 * With PUSH_DRIVER=log nothing is sent; messages are logged (dev and tests).
 */
@Injectable()
export class PushService {
  private readonly logger = new Logger('Push');
  private fcmAuth?: GoogleAuth;
  /** Messages captured in log mode, newest last. Tests read this. */
  static readonly sent: {
    userId: string;
    kind: string;
    message: PushMessage;
  }[] = [];

  constructor(
    private readonly prisma: PrismaService,
    private readonly jwt: JwtService,
    @Inject(ENV) private readonly env: Env,
  ) {}

  async incomingCall(
    hostId: string,
    p: { callId: string; callerName: string; callType: 'AUDIO' | 'VIDEO' },
  ) {
    const devices = await this.prisma.device.findMany({
      where: { userId: hostId },
    });
    const data = {
      kind: 'incoming_call',
      callId: p.callId,
      callerName: p.callerName,
      callType: p.callType,
    };
    const message = {
      title: `${p.callerName} is calling`,
      body: p.callType === 'VIDEO' ? 'Video call' : 'Audio call',
      data,
    };
    if (this.env.PUSH_DRIVER === 'log')
      return this.capture(hostId, 'incoming_call', message);
    for (const d of devices) {
      try {
        if (d.platform === 'IOS' && d.voipToken)
          await this.sendVoip(d.voipToken, data);
        else if (d.pushToken)
          await this.sendFcm(d.pushToken, message, { dataOnly: true });
      } catch (err) {
        this.logger.error({ err, hostId }, 'incoming call push failed');
      }
    }
  }

  missedCall(hostId: string, callerName: string) {
    return this.notify(hostId, 'missedCalls', {
      title: 'Missed call',
      body: `You missed a call from ${callerName}. Go online to get more calls.`,
      data: { kind: 'missed_call' },
    });
  }

  verificationResult(
    userId: string,
    decision: 'APPROVED' | 'REJECTED',
    reason?: string,
  ) {
    return this.notify(userId, 'verification', {
      title:
        decision === 'APPROVED'
          ? 'You are verified'
          : 'Verification needs another try',
      body:
        decision === 'APPROVED'
          ? 'Your profile is approved. Go online to start receiving calls.'
          : `Your verification was not approved: ${reason}. Open the app to submit again.`,
      data: { kind: 'verification', decision },
    });
  }

  payoutUpdate(userId: string, status: string, amountRupees: string) {
    const body =
      status === 'PAID'
        ? `₹${amountRupees} has been sent to your account.`
        : status === 'REJECTED' || status === 'FAILED'
          ? `Your withdrawal of ₹${amountRupees} could not be completed. The amount is back in your earnings.`
          : `Your withdrawal of ₹${amountRupees} is being processed.`;
    return this.notify(userId, 'payouts', {
      title: 'Withdrawal update',
      body,
      data: { kind: 'payout', status },
    });
  }

  offer(userId: string, title: string, body: string) {
    return this.notify(userId, 'offers', {
      title,
      body,
      data: { kind: 'offer' },
    });
  }

  async notify(
    userId: string,
    pref: PrefKey,
    message: PushMessage,
  ): Promise<void> {
    const prefs = await this.prisma.notificationPrefs.findUnique({
      where: { userId },
    });
    if (prefs && prefs[pref] === false) return;
    if (this.env.PUSH_DRIVER === 'log')
      return this.capture(userId, pref, message);
    const devices = await this.prisma.device.findMany({
      where: { userId, pushToken: { not: null } },
    });
    for (const d of devices) {
      await this.sendFcm(d.pushToken!, message).catch((err: unknown) =>
        this.logger.error({ err, userId }, 'push failed'),
      );
    }
  }

  private capture(userId: string, kind: string, message: PushMessage): void {
    PushService.sent.push({ userId, kind, message });
    if (PushService.sent.length > 500) PushService.sent.shift();
    this.logger.debug(
      { userId, kind, title: message.title },
      'push (log driver)',
    );
  }

  private async sendFcm(
    token: string,
    m: PushMessage,
    opts: { dataOnly?: boolean } = {},
  ): Promise<void> {
    if (!this.fcmAuth) {
      this.fcmAuth = new GoogleAuth({
        credentials: JSON.parse(
          this.env.FCM_SERVICE_ACCOUNT_JSON ?? '{}',
        ) as Record<string, string>,
        scopes: ['https://www.googleapis.com/auth/firebase.messaging'],
      });
    }
    const client = await this.fcmAuth.getClient();
    await client.request({
      method: 'POST',
      url: `https://fcm.googleapis.com/v1/projects/${this.env.FCM_PROJECT_ID}/messages:send`,
      data: {
        message: {
          token,
          ...(opts.dataOnly
            ? {}
            : { notification: { title: m.title, body: m.body } }),
          data: m.data ?? {},
          android: {
            priority: 'high',
            ...(opts.dataOnly ? { ttl: '30s' } : {}),
          },
          apns: { headers: { 'apns-priority': '10' } },
        },
      },
    });
  }

  private sendVoip(
    deviceToken: string,
    data: Record<string, string>,
  ): Promise<void> {
    const host =
      this.env.APNS_ENV === 'production'
        ? 'https://api.push.apple.com'
        : 'https://api.sandbox.push.apple.com';
    const token = this.jwt.sign(
      { iss: this.env.APNS_TEAM_ID },
      {
        algorithm: 'ES256',
        privateKey: this.env.APNS_PRIVATE_KEY?.replace(/\\n/g, '\n'),
        secret: this.env.APNS_PRIVATE_KEY?.replace(/\\n/g, '\n'),
        keyid: this.env.APNS_KEY_ID,
        expiresIn: '50m',
      },
    );
    return new Promise((resolve, reject) => {
      const session = connect(host);
      session.on('error', reject);
      const req = session.request({
        ':method': 'POST',
        ':path': `/3/device/${deviceToken}`,
        authorization: `bearer ${token}`,
        'apns-topic': `${this.env.APPLE_BUNDLE_ID}.voip`,
        'apns-push-type': 'voip',
        'apns-priority': '10',
        'apns-expiration': '0',
      });
      let status = 0;
      req.on('response', (h) => (status = Number(h[':status'])));
      req.on('end', () => {
        session.close();
        if (status === 200) resolve();
        else reject(new Error(`APNs returned ${status}`));
      });
      req.on('error', reject);
      req.end(JSON.stringify({ aps: {}, ...data }));
      req.resume();
    });
  }
}
