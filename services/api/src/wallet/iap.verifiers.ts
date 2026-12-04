import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { Inject, Injectable, Logger } from '@nestjs/common';
import {
  Environment,
  SignedDataVerifier,
} from '@apple/app-store-server-library';
import { GoogleAuth } from 'google-auth-library';
import { AppError } from '../common/errors';
import { ENV } from '../config/config.module';
import type { Env } from '../config/env';

export interface VerifiedPurchase {
  store: 'APPLE' | 'GOOGLE';
  productId: string;
  transactionId: string;
  originalTransactionId?: string;
  raw: unknown;
}

export interface PurchaseProof {
  store: 'APPLE' | 'GOOGLE';
  productId: string;
  /** Apple: the StoreKit 2 signed transaction (JWS). Google: the purchase token. */
  proof: string;
}

export const IAP_VERIFIER = Symbol('IAP_VERIFIER');

export interface IapVerifier {
  verify(p: PurchaseProof): Promise<VerifiedPurchase>;
  /** Google consumables must be consumed so they can be bought again. */
  consume?(p: VerifiedPurchase, proof: string): Promise<void>;
  /** Decode an App Store Server Notification V2 signed payload. */
  decodeAppleNotification?(
    signedPayload: string,
  ): Promise<{ type: string; transactionId?: string }>;
}

/**
 * For development and automated tests only. A proof of the form
 * `fake:<transactionId>` is accepted for any active product.
 * Refused at startup in production (see env.ts).
 */
@Injectable()
export class FakeIapVerifier implements IapVerifier {
  verify(p: PurchaseProof): Promise<VerifiedPurchase> {
    const m = /^fake:([A-Za-z0-9_.-]{4,80})$/.exec(p.proof);
    if (!m)
      return Promise.reject(
        new AppError('PURCHASE_INVALID', 'We could not verify this purchase.'),
      );
    return Promise.resolve({
      store: p.store,
      productId: p.productId,
      transactionId: m[1],
      raw: { fake: true },
    });
  }

  decodeAppleNotification(
    signedPayload: string,
  ): Promise<{ type: string; transactionId?: string }> {
    const m = /^fake-refund:(.+)$/.exec(signedPayload);
    return Promise.resolve(
      m ? { type: 'REFUND', transactionId: m[1] } : { type: 'UNKNOWN' },
    );
  }
}

/** Real verification against Apple (StoreKit 2 JWS) and Google Play Developer API. */
@Injectable()
export class StoreIapVerifier implements IapVerifier {
  private readonly logger = new Logger('IAP');
  private apple?: SignedDataVerifier;
  private google?: GoogleAuth;

  constructor(@Inject(ENV) private readonly env: Env) {}

  private appleVerifier(): SignedDataVerifier {
    if (this.apple) return this.apple;
    const dir = this.env.APPLE_ROOT_CERTS_DIR;
    if (!dir) throw new Error('APPLE_ROOT_CERTS_DIR is not set');
    const roots = readdirSync(dir)
      .filter((f) => f.endsWith('.cer'))
      .map((f) => readFileSync(join(dir, f)));
    this.apple = new SignedDataVerifier(
      roots,
      true,
      this.env.APPLE_IAP_ENV === 'production'
        ? Environment.PRODUCTION
        : Environment.SANDBOX,
      this.env.APPLE_BUNDLE_ID,
    );
    return this.apple;
  }

  private googleAuth(): GoogleAuth {
    if (this.google) return this.google;
    if (!this.env.GOOGLE_SERVICE_ACCOUNT_JSON)
      throw new Error('GOOGLE_SERVICE_ACCOUNT_JSON is not set');
    this.google = new GoogleAuth({
      credentials: JSON.parse(this.env.GOOGLE_SERVICE_ACCOUNT_JSON) as Record<
        string,
        string
      >,
      scopes: ['https://www.googleapis.com/auth/androidpublisher'],
    });
    return this.google;
  }

  async verify(p: PurchaseProof): Promise<VerifiedPurchase> {
    try {
      return p.store === 'APPLE'
        ? await this.verifyApple(p)
        : await this.verifyGoogle(p);
    } catch (err) {
      if (err instanceof AppError) throw err;
      this.logger.warn({ err, store: p.store }, 'purchase verification failed');
      throw new AppError(
        'PURCHASE_INVALID',
        'We could not verify this purchase.',
      );
    }
  }

  private async verifyApple(p: PurchaseProof): Promise<VerifiedPurchase> {
    const tx = await this.appleVerifier().verifyAndDecodeTransaction(p.proof);
    if (tx.productId !== p.productId || !tx.transactionId) {
      throw new AppError(
        'PURCHASE_INVALID',
        'This purchase does not match the selected pack.',
      );
    }
    if (tx.revocationDate)
      throw new AppError('PURCHASE_INVALID', 'This purchase was refunded.');
    return {
      store: 'APPLE',
      productId: tx.productId,
      transactionId: tx.transactionId,
      originalTransactionId: tx.originalTransactionId,
      raw: tx,
    };
  }

  private async verifyGoogle(p: PurchaseProof): Promise<VerifiedPurchase> {
    const client = await this.googleAuth().getClient();
    const url = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${this.env.GOOGLE_PACKAGE_NAME}/purchases/products/${encodeURIComponent(p.productId)}/tokens/${encodeURIComponent(p.proof)}`;
    const res = await client.request<{
      purchaseState?: number;
      orderId?: string;
      consumptionState?: number;
    }>({ url });
    if (res.data.purchaseState !== 0 || !res.data.orderId) {
      throw new AppError('PURCHASE_INVALID', 'This purchase is not complete.');
    }
    return {
      store: 'GOOGLE',
      productId: p.productId,
      transactionId: res.data.orderId,
      raw: res.data,
    };
  }

  async consume(v: VerifiedPurchase, proof: string): Promise<void> {
    if (v.store !== 'GOOGLE') return;
    const client = await this.googleAuth().getClient();
    await client.request({
      method: 'POST',
      url: `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${this.env.GOOGLE_PACKAGE_NAME}/purchases/products/${encodeURIComponent(v.productId)}/tokens/${encodeURIComponent(proof)}:consume`,
    });
  }

  async decodeAppleNotification(
    signedPayload: string,
  ): Promise<{ type: string; transactionId?: string }> {
    const verifier = this.appleVerifier();
    const n = await verifier.verifyAndDecodeNotification(signedPayload);
    const signedTx = n.data?.signedTransactionInfo;
    const tx = signedTx
      ? await verifier.verifyAndDecodeTransaction(signedTx)
      : undefined;
    return {
      type: String(n.notificationType),
      transactionId: tx?.transactionId,
    };
  }
}
