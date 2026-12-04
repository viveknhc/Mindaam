import { createHmac, timingSafeEqual } from 'node:crypto';
import {
  Body,
  Controller,
  Get,
  Headers,
  HttpCode,
  Post,
  Put,
  Req,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import type { Request } from 'express';
import { Inject } from '@nestjs/common';
import { z } from 'zod';
import { type AuthUser, CurrentUser, Public } from '../auth/auth.guard';
import { AppError } from '../common/errors';
import { ZodPipe } from '../common/zod.pipe';
import { ENV } from '../config/config.module';
import type { Env } from '../config/env';
import { PayoutsService } from './payouts.service';

const AccountBody = z
  .object({
    method: z.enum(['UPI', 'BANK']),
    upiId: z
      .string()
      .trim()
      .regex(
        /^[\w.-]{2,256}@[a-zA-Z]{2,64}$/,
        'Enter a valid UPI ID like name@bank',
      )
      .optional(),
    accountName: z.string().trim().min(2).max(100).optional(),
    accountNumber: z
      .string()
      .regex(/^\d{9,18}$/, 'Account number has 9 to 18 digits')
      .optional(),
    ifsc: z
      .string()
      .trim()
      .regex(/^[A-Za-z]{4}0[A-Za-z0-9]{6}$/, 'Enter a valid IFSC code')
      .optional(),
    pan: z
      .string()
      .trim()
      .regex(/^[A-Za-z]{5}\d{4}[A-Za-z]$/, 'Enter a valid PAN'),
  })
  .refine((v) => v.method !== 'UPI' || Boolean(v.upiId), {
    message: 'UPI ID is required',
    path: ['upiId'],
  })
  .refine(
    (v) =>
      v.method !== 'BANK' ||
      Boolean(v.accountNumber && v.ifsc && v.accountName),
    {
      message: 'Account name, number and IFSC are required',
      path: ['accountNumber'],
    },
  );

const WithdrawBody = z.object({ amountPaise: z.number().int().positive() });

@ApiTags('earnings')
@ApiBearerAuth()
@Controller()
export class PayoutsController {
  constructor(private readonly payouts: PayoutsService) {}

  @Get('earnings')
  earnings(@CurrentUser() user: AuthUser) {
    if (user.gender !== 'FEMALE')
      throw new AppError('NOT_A_HOST', 'Only hosts have earnings.');
    return this.payouts.earnings(user.id);
  }

  @Get('payouts/account')
  account(@CurrentUser() user: AuthUser) {
    return this.payouts.account(user.id);
  }

  @Put('payouts/account')
  saveAccount(
    @CurrentUser() user: AuthUser,
    @Body(new ZodPipe(AccountBody)) body: z.infer<typeof AccountBody>,
  ) {
    return this.payouts.saveAccount(user.id, body);
  }

  @Get('payouts')
  list(@CurrentUser() user: AuthUser) {
    return this.payouts.list(user.id);
  }

  @Post('payouts')
  request(
    @CurrentUser() user: AuthUser,
    @Body(new ZodPipe(WithdrawBody)) body: z.infer<typeof WithdrawBody>,
  ) {
    if (user.gender !== 'FEMALE')
      throw new AppError('NOT_A_HOST', 'Only hosts can withdraw.');
    return this.payouts.request(user.id, body.amountPaise);
  }
}

@ApiTags('webhooks')
@Public()
@Controller('webhooks/razorpayx')
export class RazorpayXWebhookController {
  constructor(
    private readonly payouts: PayoutsService,
    @Inject(ENV) private readonly env: Env,
  ) {}

  @Post()
  @HttpCode(200)
  async handle(
    @Req() req: Request & { rawBody?: Buffer },
    @Headers('x-razorpay-signature') signature: string | undefined,
    @Body()
    body: {
      event?: string;
      payload?: {
        payout?: { entity?: { id?: string; failure_reason?: string } };
      };
    },
  ): Promise<{ ok: true }> {
    const secret = this.env.RAZORPAYX_KEY_SECRET;
    const raw = req.rawBody?.toString('utf8') ?? '';
    const expected = secret
      ? createHmac('sha256', secret).update(raw).digest('hex')
      : '';
    if (
      !signature ||
      !expected ||
      expected.length !== signature.length ||
      !timingSafeEqual(Buffer.from(expected), Buffer.from(signature))
    ) {
      throw new AppError('UNAUTHENTICATED', 'Bad signature');
    }
    const id = body.payload?.payout?.entity?.id;
    if (id && body.event)
      await this.payouts.onProviderEvent(
        id,
        body.event,
        body.payload?.payout?.entity?.failure_reason,
      );
    return { ok: true };
  }
}
