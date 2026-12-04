import {
  Controller,
  Get,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { z } from 'zod';
import { type AuthUser, CurrentUser } from '../auth/auth.guard';
import { AppError } from '../common/errors';
import { ZodPipe } from '../common/zod.pipe';
import { HostsListService } from './hosts-list.service';
import { PresenceService } from './presence.service';

const ListQuery = z.object({
  language: z.string().max(5).optional(),
  cursor: z.coerce.number().int().min(0).optional(),
  limit: z.coerce.number().int().min(1).max(50).optional(),
});

@ApiTags('hosts')
@ApiBearerAuth()
@Controller()
export class PresenceController {
  constructor(
    private readonly presence: PresenceService,
    private readonly list: HostsListService,
  ) {}

  /** The "Online now" list for men. */
  @Get('hosts/online')
  online(
    @CurrentUser() user: AuthUser,
    @Query(new ZodPipe(ListQuery)) q: z.infer<typeof ListQuery>,
  ) {
    if (user.gender !== 'MALE')
      throw new AppError('NOT_A_CALLER', 'Only callers can browse hosts.');
    return this.list.listOnline(user.id, q);
  }

  @Get('hosts/:id')
  async profile(
    @CurrentUser() user: AuthUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    const card = await this.list.profile(user.id, id);
    if (!card)
      throw new AppError('NOT_FOUND', 'This profile is not available.');
    return card;
  }

  @Post('presence/online')
  @HttpCode(204)
  async goOnline(@CurrentUser() user: AuthUser): Promise<void> {
    await this.presence.goOnline(user.id);
  }

  @Post('presence/offline')
  @HttpCode(204)
  async goOffline(@CurrentUser() user: AuthUser): Promise<void> {
    await this.presence.goOffline(user.id);
  }

  @Post('presence/heartbeat')
  @HttpCode(200)
  async heartbeat(@CurrentUser() user: AuthUser): Promise<{ online: boolean }> {
    return { online: await this.presence.heartbeat(user.id) };
  }
}
