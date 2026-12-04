import { Module } from '@nestjs/common';
import { JwtModule } from '@nestjs/jwt';
import { AdminAuthService, AdminGuard } from './admin/admin-auth';
import { AdminAuthController, AdminController } from './admin/admin.controller';
import { AdminService, AuditService } from './admin/admin.service';
import { BillingService } from './billing/billing.service';
import { AgoraService } from './calls/agora.service';
import {
  AgoraWebhookController,
  CallsController,
} from './calls/calls.controller';
import { CallsService } from './calls/calls.service';
import { ENV } from './config/config.module';
import type { Env } from './config/env';
import { VerificationController } from './hosts/verification.controller';
import { VerificationService } from './hosts/verification.service';
import { JobsService } from './jobs/jobs.service';
import { PushService } from './notifications/push.service';
import {
  PayoutsController,
  RazorpayXWebhookController,
} from './payouts/payouts.controller';
import {
  ManualPayoutProvider,
  PAYOUT_PROVIDER,
  PayoutsService,
  RazorpayXPayoutProvider,
} from './payouts/payouts.service';
import { HostsListService } from './presence/hosts-list.service';
import { PresenceController } from './presence/presence.controller';
import { PresenceService } from './presence/presence.service';
import { RealtimeGateway } from './realtime/realtime.gateway';
import { RealtimeService } from './realtime/realtime.service';
import { ModerationService } from './safety/moderation.service';
import { SafetyController } from './safety/safety.controller';
import { SafetyService } from './safety/safety.service';
import { UsersController } from './users/users.controller';
import { UsersService } from './users/users.service';
import {
  FakeIapVerifier,
  IAP_VERIFIER,
  StoreIapVerifier,
} from './wallet/iap.verifiers';
import { PricingService } from './wallet/pricing.service';
import {
  StoreWebhookController,
  WalletController,
} from './wallet/wallet.controller';
import { WalletService } from './wallet/wallet.service';

/**
 * All product features live in one module so services can depend on each
 * other without module-import cycles. Dependency direction (no cycles):
 * Realtime ← Presence ← Billing ← Safety ← Calls ← Gateway / Jobs.
 */
@Module({
  imports: [JwtModule.register({})],
  controllers: [
    UsersController,
    PresenceController,
    CallsController,
    AgoraWebhookController,
    WalletController,
    StoreWebhookController,
    VerificationController,
    SafetyController,
    PayoutsController,
    RazorpayXWebhookController,
    AdminAuthController,
    AdminController,
  ],
  providers: [
    RealtimeService,
    RealtimeGateway,
    PresenceService,
    HostsListService,
    PricingService,
    PushService,
    BillingService,
    SafetyService,
    ModerationService,
    AgoraService,
    CallsService,
    UsersService,
    WalletService,
    VerificationService,
    PayoutsService,
    JobsService,
    AdminAuthService,
    AdminGuard,
    AdminService,
    AuditService,
    FakeIapVerifier,
    StoreIapVerifier,
    {
      provide: IAP_VERIFIER,
      inject: [ENV, FakeIapVerifier, StoreIapVerifier],
      useFactory: (env: Env, fake: FakeIapVerifier, real: StoreIapVerifier) =>
        env.IAP_VERIFY_MODE === 'fake' ? fake : real,
    },
    ManualPayoutProvider,
    RazorpayXPayoutProvider,
    {
      provide: PAYOUT_PROVIDER,
      inject: [ENV, ManualPayoutProvider, RazorpayXPayoutProvider],
      useFactory: (
        env: Env,
        manual: ManualPayoutProvider,
        rzp: RazorpayXPayoutProvider,
      ) => (env.PAYOUT_DRIVER === 'razorpayx' ? rzp : manual),
    },
  ],
  exports: [
    JobsService,
    BillingService,
    CallsService,
    PresenceService,
    WalletService,
    PayoutsService,
  ],
})
export class DomainModule {}
