import { Body, Controller, HttpCode, Ip, Post } from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { z } from 'zod';
import { ZodPipe } from '../common/zod.pipe';
import { Public } from './auth.guard';
import {
  EmailRequest,
  EmailVerify,
  PhoneRequest,
  PhoneVerify,
  RefreshBody,
} from './auth.dto';
import { AuthService } from './auth.service';

@ApiTags('auth')
@Public()
@Controller('auth')
export class AuthController {
  constructor(private readonly auth: AuthService) {}

  @Post('phone/request')
  @HttpCode(200)
  requestPhone(
    @Body(new ZodPipe(PhoneRequest)) body: z.infer<typeof PhoneRequest>,
    @Ip() ip: string,
  ) {
    return this.auth.requestPhoneCode(body.phone, ip);
  }

  @Post('phone/verify')
  @HttpCode(200)
  verifyPhone(
    @Body(new ZodPipe(PhoneVerify)) body: z.infer<typeof PhoneVerify>,
  ) {
    return this.auth.verifyPhone(body.phone, body.code);
  }

  @Post('email/request')
  @HttpCode(200)
  requestEmail(
    @Body(new ZodPipe(EmailRequest)) body: z.infer<typeof EmailRequest>,
    @Ip() ip: string,
  ) {
    return this.auth.requestEmailCode(body.email, ip);
  }

  @Post('email/verify')
  @HttpCode(200)
  verifyEmail(
    @Body(new ZodPipe(EmailVerify)) body: z.infer<typeof EmailVerify>,
  ) {
    return this.auth.verifyEmail(body.email, body.code);
  }

  @Post('refresh')
  @HttpCode(200)
  refresh(@Body(new ZodPipe(RefreshBody)) body: z.infer<typeof RefreshBody>) {
    return this.auth.refresh(body.refreshToken);
  }

  @Post('logout')
  @HttpCode(204)
  async logout(
    @Body(new ZodPipe(RefreshBody)) body: z.infer<typeof RefreshBody>,
  ): Promise<void> {
    await this.auth.logout(body.refreshToken);
  }
}
