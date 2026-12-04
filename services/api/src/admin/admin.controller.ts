import {
  Body,
  Controller,
  Get,
  Header,
  HttpCode,
  Ip,
  Param,
  ParseUUIDPipe,
  Post,
  Put,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { z } from 'zod';
import { Public } from '../auth/auth.guard';
import { ZodPipe } from '../common/zod.pipe';
import { VerificationService } from '../hosts/verification.service';
import { PayoutsService } from '../payouts/payouts.service';
import { PricingService } from '../wallet/pricing.service';
import { WalletService } from '../wallet/wallet.service';
import {
  AdminAuthService,
  AdminGuard,
  type AdminPrincipal,
  CurrentAdmin,
  Roles,
} from './admin-auth';
import { AdminService, AuditService } from './admin.service';

const LoginBody = z.object({
  email: z.string().email(),
  password: z.string().min(1),
});
const CreateAdminBody = z.object({
  email: z.string().email(),
  name: z.string().min(2).max(60),
  role: z.enum(['SUPER_ADMIN', 'OPERATOR', 'FINANCE', 'MODERATOR']),
  password: z.string().min(12, 'Use at least 12 characters'),
});
const UserQuery = z.object({
  q: z.string().max(100).optional(),
  gender: z.enum(['MALE', 'FEMALE']).optional(),
  status: z.enum(['ACTIVE', 'SUSPENDED', 'BLOCKED', 'DELETED']).optional(),
  limit: z.coerce.number().int().min(1).max(200).optional(),
});
const StatusBody = z.object({
  action: z.enum(['suspend', 'block', 'reinstate']),
  reason: z.string().trim().min(3).max(300),
});
const AdjustBody = z
  .object({
    coins: z.number().int().optional(),
    paise: z.number().int().optional(),
    note: z.string().trim().min(3).max(300),
  })
  .refine(
    (v) => (v.coins ?? 0) !== 0 || (v.paise ?? 0) !== 0,
    'Enter coins or an amount',
  );
const DecisionBody = z.object({
  decision: z.enum(['APPROVED', 'REJECTED']),
  reason: z.string().trim().max(300).optional(),
});
const ReportQuery = z.object({
  status: z.enum(['OPEN', 'ACTIONED', 'DISMISSED']).optional(),
});
const ReportAction = z.object({
  action: z.enum(['dismiss', 'warn', 'suspend', 'block']),
  note: z.string().trim().max(300).optional(),
});
const PricingBody = z
  .object({
    audioCoinsPerMinute: z.number().int().min(1).max(10_000),
    videoCoinsPerMinute: z.number().int().min(1).max(10_000),
    hostAudioPaisePerMinute: z.number().int().min(0).max(1_000_000),
    hostVideoPaisePerMinute: z.number().int().min(0).max(1_000_000),
    onlineBonusPaisePerHour: z.number().int().min(0).max(1_000_000),
    onlineBonusMinAnswerRate: z.number().min(0).max(1),
    welcomeBonusCoins: z.number().int().min(0).max(10_000),
    minWithdrawalPaise: z.number().int().min(100).max(100_000_000),
    tdsPercent: z.number().min(0).max(50),
  })
  .partial();
const PackBody = z.object({
  id: z.string().regex(/^[a-z0-9_-]{2,40}$/),
  name: z.string().min(2).max(40),
  coins: z.number().int().min(1),
  pricePaise: z.number().int().min(100),
  appleProductId: z.string().min(3),
  googleProductId: z.string().min(3),
  highlighted: z.boolean().default(false),
  active: z.boolean().default(true),
  sortOrder: z.number().int().default(0),
});
const PayoutQuery = z.object({
  status: z
    .enum(['REQUESTED', 'APPROVED', 'PROCESSING', 'PAID', 'REJECTED', 'FAILED'])
    .optional(),
});
const PaidBody = z.object({ reference: z.string().trim().min(3).max(100) });
const RejectBody = z.object({ reason: z.string().trim().min(3).max(300) });
const CampaignBody = z.object({
  audience: z.enum(['ALL', 'MALE', 'FEMALE']),
  title: z.string().trim().min(3).max(60),
  body: z.string().trim().min(3).max(200),
});
const AuditQuery = z.object({
  targetType: z.string().optional(),
  targetId: z.string().optional(),
  adminId: z.string().uuid().optional(),
  limit: z.coerce.number().int().min(1).max(500).optional(),
});

@ApiTags('admin')
@Public()
@Controller('admin/auth')
export class AdminAuthController {
  constructor(private readonly auth: AdminAuthService) {}

  @Post('login')
  @HttpCode(200)
  login(
    @Body(new ZodPipe(LoginBody)) body: z.infer<typeof LoginBody>,
    @Ip() ip: string,
  ) {
    return this.auth.login(body.email, body.password, ip);
  }
}

/** Every admin route: @Public skips the app-user guard, AdminGuard checks the admin token. */
@ApiTags('admin')
@ApiBearerAuth()
@Public()
@UseGuards(AdminGuard)
@Controller('admin')
export class AdminController {
  constructor(
    private readonly admin: AdminService,
    private readonly audit: AuditService,
    private readonly auth: AdminAuthService,
    private readonly verification: VerificationService,
    private readonly payouts: PayoutsService,
    private readonly pricing: PricingService,
    private readonly wallet: WalletService,
  ) {}

  @Get('me')
  me(@CurrentAdmin() a: AdminPrincipal) {
    return a;
  }

  @Get('dashboard')
  dashboard() {
    return this.admin.dashboard();
  }

  @Roles('SUPER_ADMIN')
  @Post('admins')
  async createAdmin(
    @CurrentAdmin() a: AdminPrincipal,
    @Body(new ZodPipe(CreateAdminBody)) body: z.infer<typeof CreateAdminBody>,
  ) {
    const created = await this.auth.createAdmin(body);
    await this.audit.log(a.id, 'admin.create', 'AdminUser', created.id, null, {
      email: created.email,
      role: created.role,
    });
    return created;
  }

  // ---- verification ----

  @Roles('OPERATOR', 'MODERATOR')
  @Get('verifications')
  verifications() {
    return this.verification.queue();
  }

  @Roles('OPERATOR', 'MODERATOR')
  @Post('verifications/:userId')
  @HttpCode(204)
  async decide(
    @CurrentAdmin() a: AdminPrincipal,
    @Param('userId', ParseUUIDPipe) userId: string,
    @Body(new ZodPipe(DecisionBody)) body: z.infer<typeof DecisionBody>,
  ): Promise<void> {
    await this.verification.decide(userId, a.id, body.decision, body.reason);
    await this.audit.log(
      a.id,
      `verification.${body.decision.toLowerCase()}`,
      'User',
      userId,
      null,
      body,
    );
  }

  // ---- users ----

  @Get('users')
  users(@Query(new ZodPipe(UserQuery)) q: z.infer<typeof UserQuery>) {
    return this.admin.searchUsers({
      query: q.q,
      gender: q.gender,
      status: q.status,
      limit: q.limit,
    });
  }

  @Get('users/:id')
  user(@Param('id', ParseUUIDPipe) id: string) {
    return this.admin.userDetail(id);
  }

  @Roles('OPERATOR', 'MODERATOR')
  @Post('users/:id/status')
  async status(
    @CurrentAdmin() a: AdminPrincipal,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(StatusBody)) body: z.infer<typeof StatusBody>,
  ) {
    const r = await this.admin.setStatus(id, body.action, body.reason);
    await this.audit.log(a.id, `user.${body.action}`, 'User', id, r.before, {
      ...r.after,
      reason: body.reason,
    });
    return r.after;
  }

  @Roles('FINANCE')
  @Post('users/:id/adjust')
  async adjust(
    @CurrentAdmin() a: AdminPrincipal,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(AdjustBody)) body: z.infer<typeof AdjustBody>,
  ) {
    const result = await this.wallet.adjust(
      id,
      'ADJUSTMENT',
      { coins: body.coins, paise: body.paise },
      body.note,
      a.id,
    );
    await this.audit.log(a.id, 'wallet.adjust', 'User', id, null, {
      ...body,
      result,
    });
    return result;
  }

  // ---- reports ----

  @Roles('MODERATOR', 'OPERATOR')
  @Get('reports')
  reports(@Query(new ZodPipe(ReportQuery)) q: z.infer<typeof ReportQuery>) {
    return this.admin.reports(q.status);
  }

  @Roles('MODERATOR', 'OPERATOR')
  @Post('reports/:id/action')
  async reportAction(
    @CurrentAdmin() a: AdminPrincipal,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(ReportAction)) body: z.infer<typeof ReportAction>,
  ) {
    const r = await this.admin.actOnReport(id, a.id, body.action, body.note);
    await this.audit.log(
      a.id,
      `report.${body.action}`,
      'Report',
      id,
      null,
      body,
    );
    return r;
  }

  // ---- pricing ----

  @Get('pricing')
  getPricing() {
    return this.pricing.current();
  }

  @Roles('FINANCE')
  @Put('pricing')
  async setPricing(
    @CurrentAdmin() a: AdminPrincipal,
    @Body(new ZodPipe(PricingBody)) body: z.infer<typeof PricingBody>,
  ) {
    const r = await this.admin.updatePricing(a.id, body);
    await this.audit.log(
      a.id,
      'pricing.update',
      'PricingConfig',
      'current',
      r.before,
      r.after,
    );
    return r.after;
  }

  @Get('coin-packs')
  packs() {
    return this.pricing.packs(true);
  }

  @Roles('FINANCE')
  @Put('coin-packs')
  async setPack(
    @CurrentAdmin() a: AdminPrincipal,
    @Body(new ZodPipe(PackBody)) body: z.infer<typeof PackBody>,
  ) {
    const r = await this.admin.upsertPack(body);
    await this.audit.log(
      a.id,
      'coinpack.upsert',
      'CoinPack',
      body.id,
      r.before,
      r.after,
    );
    return r.after;
  }

  // ---- payouts ----

  @Roles('FINANCE')
  @Get('payouts')
  payoutList(@Query(new ZodPipe(PayoutQuery)) q: z.infer<typeof PayoutQuery>) {
    return this.payouts.adminList(q.status);
  }

  @Roles('FINANCE')
  @Get('payouts/export.csv')
  @Header('content-type', 'text/csv; charset=utf-8')
  @Header('content-disposition', 'attachment; filename="payouts.csv"')
  async payoutCsv(
    @Query(new ZodPipe(PayoutQuery)) q: z.infer<typeof PayoutQuery>,
  ) {
    return this.payouts.csv(await this.payouts.adminList(q.status));
  }

  @Roles('FINANCE')
  @Post('payouts/:id/approve')
  async approve(
    @CurrentAdmin() a: AdminPrincipal,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    const p = await this.payouts.approve(id, a.id);
    await this.audit.log(a.id, 'payout.approve', 'PayoutRequest', id, null, {
      status: p.status,
    });
    return p;
  }

  @Roles('FINANCE')
  @Post('payouts/:id/paid')
  async paid(
    @CurrentAdmin() a: AdminPrincipal,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(PaidBody)) body: z.infer<typeof PaidBody>,
  ) {
    const p = await this.payouts.markPaid(id, a.id, body.reference);
    await this.audit.log(a.id, 'payout.paid', 'PayoutRequest', id, null, body);
    return p;
  }

  @Roles('FINANCE')
  @Post('payouts/:id/reject')
  async reject(
    @CurrentAdmin() a: AdminPrincipal,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(RejectBody)) body: z.infer<typeof RejectBody>,
  ) {
    const p = await this.payouts.reject(id, a.id, body.reason);
    await this.audit.log(
      a.id,
      'payout.reject',
      'PayoutRequest',
      id,
      null,
      body,
    );
    return p;
  }

  // ---- campaigns & audit ----

  @Roles('OPERATOR')
  @Post('campaigns')
  async campaign(
    @CurrentAdmin() a: AdminPrincipal,
    @Body(new ZodPipe(CampaignBody)) body: z.infer<typeof CampaignBody>,
  ) {
    const sent = await this.admin.campaign(
      body.audience,
      body.title,
      body.body,
    );
    await this.audit.log(
      a.id,
      'campaign.send',
      'Campaign',
      body.audience,
      null,
      { ...body, sent },
    );
    return { sent };
  }

  @Get('audit')
  auditLog(@Query(new ZodPipe(AuditQuery)) q: z.infer<typeof AuditQuery>) {
    return this.audit.list(q);
  }
}
