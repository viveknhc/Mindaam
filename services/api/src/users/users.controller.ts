import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Patch,
  Post,
  Put,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { z } from 'zod';
import { type AuthUser, CurrentUser } from '../auth/auth.guard';
import { ZodPipe } from '../common/zod.pipe';
import {
  CURRENT_TERMS_VERSION,
  ConsentBody,
  DeviceBody,
  GenderBody,
  NotificationPrefsBody,
  ProfileUpdate,
} from './users.dto';
import { UsersService } from './users.service';

@ApiTags('me')
@ApiBearerAuth()
@Controller('me')
export class UsersController {
  constructor(private readonly users: UsersService) {}

  @Get()
  me(@CurrentUser() user: AuthUser) {
    return this.users.me(user.id);
  }

  @Get('terms')
  terms() {
    return { version: CURRENT_TERMS_VERSION, url: 'https://mindaam.app/terms' };
  }

  @Patch('profile')
  update(
    @CurrentUser() user: AuthUser,
    @Body(new ZodPipe(ProfileUpdate)) body: z.infer<typeof ProfileUpdate>,
  ) {
    return this.users.updateProfile(user.id, body);
  }

  @Post('gender')
  @HttpCode(200)
  gender(
    @CurrentUser() user: AuthUser,
    @Body(new ZodPipe(GenderBody)) body: z.infer<typeof GenderBody>,
  ) {
    return this.users.setGender(user.id, body.gender);
  }

  @Post('consent')
  @HttpCode(200)
  consent(
    @CurrentUser() user: AuthUser,
    @Body(new ZodPipe(ConsentBody)) body: z.infer<typeof ConsentBody>,
  ) {
    return this.users.consent(user.id, body);
  }

  @Put('device')
  @HttpCode(204)
  async device(
    @CurrentUser() user: AuthUser,
    @Body(new ZodPipe(DeviceBody)) body: z.infer<typeof DeviceBody>,
  ) {
    await this.users.registerDevice(user.id, body);
  }

  @Get('notifications')
  prefs(@CurrentUser() user: AuthUser) {
    return this.users.notificationPrefs(user.id);
  }

  @Patch('notifications')
  setPrefs(
    @CurrentUser() user: AuthUser,
    @Body(new ZodPipe(NotificationPrefsBody))
    body: z.infer<typeof NotificationPrefsBody>,
  ) {
    return this.users.notificationPrefs(user.id, body);
  }

  @Delete()
  @HttpCode(204)
  async remove(@CurrentUser() user: AuthUser): Promise<void> {
    await this.users.deleteAccount(user.id);
  }
}
