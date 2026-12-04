import { Injectable } from '@nestjs/common';
import { AppError } from '../common/errors';
import { PrismaService } from '../prisma/prisma.service';
import { OtpService } from './otp.service';
import { TokenPair, TokenService } from './token.service';

export interface LoginResult extends TokenPair {
  isNewUser: boolean;
  userId: string;
}

@Injectable()
export class AuthService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly otp: OtpService,
    private readonly tokens: TokenService,
  ) {}

  requestPhoneCode(phone: string, ip: string) {
    return this.otp.request('sms', phone, ip);
  }

  requestEmailCode(email: string, ip: string) {
    return this.otp.request('email', email, ip);
  }

  async verifyPhone(phone: string, code: string): Promise<LoginResult> {
    await this.otp.verify(phone, code);
    return this.loginOrCreate({ phone });
  }

  async verifyEmail(email: string, code: string): Promise<LoginResult> {
    await this.otp.verify(email, code);
    return this.loginOrCreate({ email });
  }

  refresh(refreshToken: string): Promise<TokenPair> {
    return this.tokens.rotate(refreshToken);
  }

  logout(refreshToken: string): Promise<void> {
    return this.tokens.revoke(refreshToken);
  }

  private async loginOrCreate(
    where: { phone: string } | { email: string },
  ): Promise<LoginResult> {
    let user = await this.prisma.user.findUnique({ where });
    let isNewUser = false;
    if (user?.status === 'BLOCKED') {
      throw new AppError(
        'ACCOUNT_BLOCKED',
        'This account has been blocked. Contact support if you think this is a mistake.',
      );
    }
    if (!user) {
      user = await this.prisma.user.create({
        data: {
          ...where,
          wallet: { create: {} },
          notificationPrefs: { create: {} },
        },
      });
      isNewUser = true;
    }
    await this.prisma.user.update({
      where: { id: user.id },
      data: { lastSeenAt: new Date() },
    });
    const pair = await this.tokens.issue(user.id);
    return { ...pair, isNewUser, userId: user.id };
  }
}
