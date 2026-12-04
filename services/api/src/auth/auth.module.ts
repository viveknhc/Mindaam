import { Global, Module } from '@nestjs/common';
import { APP_GUARD } from '@nestjs/core';
import { JwtModule } from '@nestjs/jwt';
import { ENV } from '../config/config.module';
import type { Env } from '../config/env';
import { AuthController } from './auth.controller';
import { AuthGuard } from './auth.guard';
import { AuthService } from './auth.service';
import { ConsoleOtpSender, Msg91OtpSender, OTP_SENDER } from './otp.provider';
import { OtpService } from './otp.service';
import { TokenService } from './token.service';

@Global()
@Module({
  imports: [JwtModule.register({})],
  controllers: [AuthController],
  providers: [
    AuthService,
    OtpService,
    TokenService,
    ConsoleOtpSender,
    Msg91OtpSender,
    {
      provide: OTP_SENDER,
      inject: [ENV, ConsoleOtpSender, Msg91OtpSender],
      useFactory: (env: Env, c: ConsoleOtpSender, m: Msg91OtpSender) =>
        env.OTP_PROVIDER === 'msg91' ? m : c,
    },
    { provide: APP_GUARD, useClass: AuthGuard },
  ],
  exports: [TokenService],
})
export class AuthModule {}
