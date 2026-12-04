import { Injectable } from '@nestjs/common';
import type { Gender, Prisma, User } from '@prisma/client';
import { z } from 'zod';
import { AppError } from '../common/errors';
import { PrismaService } from '../prisma/prisma.service';
import { PresenceService } from '../presence/presence.service';
import { TokenService } from '../auth/token.service';
import { isAdult } from './age';
import {
  CURRENT_TERMS_VERSION,
  ConsentBody,
  DeviceBody,
  NotificationPrefsBody,
  ProfileUpdate,
} from './users.dto';

export interface MeView {
  id: string;
  phone: string | null;
  email: string | null;
  gender: Gender | null;
  name: string | null;
  dateOfBirth: string | null;
  languages: string[];
  bio: string | null;
  photoUrls: string[];
  status: string;
  profileComplete: boolean;
  needsConsent: boolean;
  coinBalance: number;
  earningsPaise: number;
  verificationStatus: string | null;
}

export function isProfileComplete(
  u: Pick<
    User,
    'gender' | 'name' | 'dateOfBirth' | 'ageConfirmedAt' | 'languages'
  >,
): boolean {
  return Boolean(
    u.gender &&
    u.name &&
    u.dateOfBirth &&
    u.ageConfirmedAt &&
    u.languages.length,
  );
}

@Injectable()
export class UsersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly tokens: TokenService,
    private readonly presence: PresenceService,
  ) {}

  async me(userId: string): Promise<MeView> {
    const u = await this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
      include: { wallet: true, host: { select: { verificationStatus: true } } },
    });
    return {
      id: u.id,
      phone: u.phone,
      email: u.email,
      gender: u.gender,
      name: u.name,
      dateOfBirth: u.dateOfBirth
        ? u.dateOfBirth.toISOString().slice(0, 10)
        : null,
      languages: u.languages,
      bio: u.bio,
      photoUrls: u.photoUrls,
      status: u.status,
      profileComplete: isProfileComplete(u),
      needsConsent:
        !u.ageConfirmedAt || u.termsVersion !== CURRENT_TERMS_VERSION,
      coinBalance: u.wallet?.coinBalance ?? 0,
      earningsPaise: u.wallet?.earningsPaise ?? 0,
      verificationStatus: u.host?.verificationStatus ?? null,
    };
  }

  async updateProfile(
    userId: string,
    input: z.infer<typeof ProfileUpdate>,
  ): Promise<MeView> {
    if (input.dateOfBirth && !isAdult(input.dateOfBirth)) {
      throw new AppError(
        'UNDER_AGE',
        'You must be 18 or older to use Mindaam.',
      );
    }
    await this.prisma.user.update({ where: { id: userId }, data: input });
    return this.me(userId);
  }

  /** Gender is chosen once. Women get a host profile that starts unverified. */
  async setGender(userId: string, gender: Gender): Promise<MeView> {
    const u = await this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
    });
    if (u.gender && u.gender !== gender) {
      throw new AppError(
        'GENDER_LOCKED',
        'Gender cannot be changed after sign-up. Contact support if this is wrong.',
      );
    }
    if (!u.gender) {
      const data: Prisma.UserUpdateInput = { gender };
      if (gender === 'FEMALE') data.host = { create: {} };
      await this.prisma.user.update({ where: { id: userId }, data });
    }
    return this.me(userId);
  }

  async consent(
    userId: string,
    input: z.infer<typeof ConsentBody>,
  ): Promise<MeView> {
    if (input.termsVersion !== CURRENT_TERMS_VERSION) {
      throw new AppError(
        'CONFLICT',
        'The terms have been updated. Reload and accept the latest version.',
      );
    }
    const now = new Date();
    await this.prisma.user.update({
      where: { id: userId },
      data: {
        ageConfirmedAt: now,
        termsAcceptedAt: now,
        termsVersion: input.termsVersion,
      },
    });
    return this.me(userId);
  }

  async registerDevice(
    userId: string,
    input: z.infer<typeof DeviceBody>,
  ): Promise<void> {
    await this.prisma.device.upsert({
      where: { userId_platform: { userId, platform: input.platform } },
      create: { userId, ...input },
      update: input,
    });
  }

  async notificationPrefs(
    userId: string,
    input?: z.infer<typeof NotificationPrefsBody>,
  ) {
    if (input && Object.keys(input).length) {
      return this.prisma.notificationPrefs.upsert({
        where: { userId },
        create: { userId, ...input },
        update: input,
      });
    }
    return this.prisma.notificationPrefs.upsert({
      where: { userId },
      create: { userId },
      update: {},
    });
  }

  /**
   * In-app account deletion (App Store rule 5.1.1). Personal data is removed
   * immediately; the ledger and call records stay (anonymised) because they
   * are financial records we must keep.
   */
  async deleteAccount(userId: string): Promise<void> {
    await this.presence.forceOffline(userId);
    await this.tokens.revokeAll(userId);
    await this.prisma.$transaction([
      this.prisma.device.deleteMany({ where: { userId } }),
      this.prisma.payoutAccount.deleteMany({ where: { userId } }),
      this.prisma.user.update({
        where: { id: userId },
        data: {
          status: 'DELETED',
          deletedAt: new Date(),
          phone: null,
          email: null,
          name: 'Deleted user',
          bio: null,
          photoUrls: [],
          dateOfBirth: null,
        },
      }),
      this.prisma.hostProfile.updateMany({
        where: { userId },
        data: { selfieKey: null, idDocumentKey: null },
      }),
    ]);
  }
}
