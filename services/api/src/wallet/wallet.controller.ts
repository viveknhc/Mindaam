import { Body, Controller, Get, HttpCode, Post, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { z } from 'zod';
import { type AuthUser, CurrentUser, Public } from '../auth/auth.guard';
import { ZodPipe } from '../common/zod.pipe';
import { WalletService } from './wallet.service';

const PurchaseBody = z.object({
  store: z.enum(['APPLE', 'GOOGLE']),
  productId: z.string().min(1).max(200),
  proof: z.string().min(4).max(20_000),
});
const HistoryQuery = z.object({
  cursor: z.string().uuid().optional(),
  limit: z.coerce.number().int().min(1).max(100).optional(),
});

@ApiTags('wallet')
@ApiBearerAuth()
@Controller('wallet')
export class WalletController {
  constructor(private readonly wallet: WalletService) {}

  @Get()
  summary(@CurrentUser() user: AuthUser) {
    return this.wallet.summary(user.id);
  }

  @Get('history')
  history(
    @CurrentUser() user: AuthUser,
    @Query(new ZodPipe(HistoryQuery)) q: z.infer<typeof HistoryQuery>,
  ) {
    return this.wallet.history(user.id, q.cursor, q.limit);
  }

  @Post('purchases')
  @HttpCode(200)
  redeem(
    @CurrentUser() user: AuthUser,
    @Body(new ZodPipe(PurchaseBody)) body: z.infer<typeof PurchaseBody>,
  ) {
    return this.wallet.redeemPurchase(user.id, body);
  }
}

/** Store refund notifications. */
@ApiTags('webhooks')
@Public()
@Controller('webhooks')
export class StoreWebhookController {
  constructor(private readonly wallet: WalletService) {}

  /** App Store Server Notifications V2. */
  @Post('apple')
  @HttpCode(200)
  async apple(@Body() body: { signedPayload?: string }): Promise<{ ok: true }> {
    if (body?.signedPayload)
      await this.wallet.handleAppleNotification(body.signedPayload);
    return { ok: true };
  }

  /** Google Play Voided Purchases via Pub/Sub push subscription. */
  @Post('google')
  @HttpCode(200)
  async google(
    @Body() body: { message?: { data?: string } },
  ): Promise<{ ok: true }> {
    const data = body?.message?.data;
    if (data) {
      const decoded = JSON.parse(
        Buffer.from(data, 'base64').toString('utf8'),
      ) as {
        voidedPurchaseNotification?: { orderId?: string };
      };
      const orderId = decoded.voidedPurchaseNotification?.orderId;
      if (orderId) await this.wallet.handleGoogleVoided(orderId);
    }
    return { ok: true };
  }
}
