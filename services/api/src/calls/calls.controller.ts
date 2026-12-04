import {
  Body,
  Controller,
  Get,
  Headers,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  Req,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import type { Request } from 'express';
import { z } from 'zod';
import { type AuthUser, CurrentUser, Public } from '../auth/auth.guard';
import { AppError } from '../common/errors';
import { ZodPipe } from '../common/zod.pipe';
import { AgoraService } from './agora.service';
import { CallsService } from './calls.service';

const StartBody = z.object({
  hostId: z.string().uuid(),
  type: z.enum(['AUDIO', 'VIDEO']),
});
const RateBody = z.object({
  stars: z.number().int().min(1).max(5),
  comment: z.string().trim().max(300).optional(),
});
const HistoryQuery = z.object({
  cursor: z.string().uuid().optional(),
  limit: z.coerce.number().int().min(1).max(50).optional(),
});

@ApiTags('calls')
@ApiBearerAuth()
@Controller('calls')
export class CallsController {
  constructor(
    private readonly calls: CallsService,
    private readonly agora: AgoraService,
  ) {}

  @Post()
  start(
    @CurrentUser() user: AuthUser,
    @Body(new ZodPipe(StartBody)) body: z.infer<typeof StartBody>,
  ) {
    return this.calls.start(user.id, body.hostId, body.type);
  }

  @Get()
  history(
    @CurrentUser() user: AuthUser,
    @Query(new ZodPipe(HistoryQuery)) q: z.infer<typeof HistoryQuery>,
  ) {
    return this.calls.history(user.id, q.cursor, q.limit);
  }

  @Post(':id/accept')
  @HttpCode(200)
  accept(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.calls.accept(user.id, id);
  }

  @Post(':id/decline')
  @HttpCode(204)
  async decline(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
  ): Promise<void> {
    await this.calls.decline(user.id, id);
  }

  @Post(':id/cancel')
  @HttpCode(204)
  async cancel(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
  ): Promise<void> {
    await this.calls.cancel(user.id, id);
  }

  @Post(':id/end')
  @HttpCode(200)
  async end(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return (
      (await this.calls.hangUp(user.id, id)) ?? { callId: id, ended: false }
    );
  }

  @Get(':id/join')
  join(@CurrentUser() user: AuthUser, @Param('id', ParseUUIDPipe) id: string) {
    return this.calls.joinInfo(user.id, id);
  }

  @Post(':id/heartbeat')
  @HttpCode(200)
  async heartbeat(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return { ok: await this.calls.heartbeat(user.id, id) };
  }

  @Post(':id/rating')
  @HttpCode(204)
  async rate(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(RateBody)) body: z.infer<typeof RateBody>,
  ): Promise<void> {
    await this.calls.rate(user.id, id, body.stars, body.comment);
  }
}

/** Agora channel events. Event 104 = user left channel, payload includes duration. */
@ApiTags('webhooks')
@Public()
@Controller('webhooks/agora')
export class AgoraWebhookController {
  constructor(
    private readonly calls: CallsService,
    private readonly agora: AgoraService,
  ) {}

  @Post()
  @HttpCode(200)
  async handle(
    @Req() req: Request & { rawBody?: Buffer },
    @Headers('agora-signature-v2') signature: string | undefined,
    @Body()
    body: {
      eventType?: number;
      payload?: { channelName?: string; duration?: number };
    },
  ): Promise<{ ok: true }> {
    const raw = req.rawBody?.toString('utf8') ?? JSON.stringify(body);
    if (!this.agora.verifyWebhook(raw, signature))
      throw new AppError('UNAUTHENTICATED', 'Bad signature');
    if (
      body.eventType === 104 &&
      body.payload?.channelName &&
      typeof body.payload.duration === 'number'
    ) {
      await this.calls.recordSdkUsage(
        body.payload.channelName,
        body.payload.duration,
      );
    }
    return { ok: true };
  }
}
