import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Post,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { z } from 'zod';
import { type AuthUser, CurrentUser, Public } from '../auth/auth.guard';
import { ZodPipe } from '../common/zod.pipe';
import { ModerationService } from './moderation.service';
import { REPORT_REASONS, SafetyService } from './safety.service';

const ReportBody = z.object({
  reportedId: z.string().uuid(),
  callId: z.string().uuid().optional(),
  reason: z.enum(REPORT_REASONS),
  details: z.string().trim().max(1000).optional(),
});
const BlockBody = z.object({ userId: z.string().uuid() });
const FrameBody = z.object({ image: z.string().min(100).max(300_000) });

@ApiTags('safety')
@ApiBearerAuth()
@Controller()
export class SafetyController {
  constructor(
    private readonly safety: SafetyService,
    private readonly moderation: ModerationService,
  ) {}

  @Public()
  @Get('support')
  support() {
    return this.safety.support();
  }

  @Get('reports/reasons')
  reasons() {
    return REPORT_REASONS;
  }

  @Post('reports')
  report(
    @CurrentUser() user: AuthUser,
    @Body(new ZodPipe(ReportBody)) body: z.infer<typeof ReportBody>,
  ) {
    return this.safety.report(user.id, body);
  }

  @Get('blocks')
  blocks(@CurrentUser() user: AuthUser) {
    return this.safety.listBlocked(user.id);
  }

  @Post('blocks')
  @HttpCode(204)
  async block(
    @CurrentUser() user: AuthUser,
    @Body(new ZodPipe(BlockBody)) body: z.infer<typeof BlockBody>,
  ) {
    await this.safety.block(user.id, body.userId);
  }

  @Delete('blocks/:userId')
  @HttpCode(204)
  async unblock(
    @CurrentUser() user: AuthUser,
    @Param('userId', ParseUUIDPipe) userId: string,
  ) {
    await this.safety.unblock(user.id, userId);
  }

  @Post('calls/:id/frame')
  @HttpCode(200)
  frame(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(FrameBody)) body: z.infer<typeof FrameBody>,
  ) {
    return this.moderation.checkFrame(user.id, id, body.image);
  }
}
