import { createHash, randomBytes, randomUUID } from 'node:crypto';
import { Inject, Injectable } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { AppError } from '../common/errors';
import { ENV } from '../config/config.module';
import type { Env } from '../config/env';
import { PrismaService } from '../prisma/prisma.service';

export interface AccessClaims {
  sub: string;
  typ: 'user' | 'admin';
  role?: string;
}

export interface TokenPair {
  accessToken: string;
  refreshToken: string;
  expiresIn: number;
}

const sha256 = (s: string) => createHash('sha256').update(s).digest('hex');

/**
 * Access tokens are short-lived JWTs. Refresh tokens are random strings stored
 * hashed; each use rotates them. Reusing an already-rotated refresh token
 * revokes the whole family (it means the token was stolen).
 */
@Injectable()
export class TokenService {
  constructor(
    private readonly jwt: JwtService,
    private readonly prisma: PrismaService,
    @Inject(ENV) private readonly env: Env,
  ) {}

  signAccess(claims: AccessClaims): string {
    return this.jwt.sign(claims, {
      secret: this.env.JWT_ACCESS_SECRET,
      expiresIn: this.env.JWT_ACCESS_TTL_SECONDS,
    });
  }

  verifyAccess(token: string): AccessClaims {
    try {
      return this.jwt.verify<AccessClaims>(token, {
        secret: this.env.JWT_ACCESS_SECRET,
      });
    } catch (e) {
      if (e instanceof Error && e.name === 'TokenExpiredError') {
        throw new AppError('TOKEN_EXPIRED', 'Your session has expired.');
      }
      throw new AppError('UNAUTHENTICATED', 'Sign in to continue.');
    }
  }

  async issue(
    userId: string,
    family: string = randomUUID(),
  ): Promise<TokenPair> {
    const refreshToken = randomBytes(48).toString('base64url');
    await this.prisma.refreshToken.create({
      data: {
        userId,
        family,
        tokenHash: sha256(refreshToken),
        expiresAt: new Date(
          Date.now() + this.env.JWT_REFRESH_TTL_DAYS * 86_400_000,
        ),
      },
    });
    return {
      accessToken: this.signAccess({ sub: userId, typ: 'user' }),
      refreshToken,
      expiresIn: this.env.JWT_ACCESS_TTL_SECONDS,
    };
  }

  async rotate(refreshToken: string): Promise<TokenPair> {
    const row = await this.prisma.refreshToken.findUnique({
      where: { tokenHash: sha256(refreshToken) },
      include: { user: { select: { status: true } } },
    });
    if (!row) throw new AppError('UNAUTHENTICATED', 'Sign in to continue.');
    if (row.revokedAt) {
      // Reuse of a rotated token: assume theft, kill the whole family.
      await this.prisma.refreshToken.updateMany({
        where: { family: row.family, revokedAt: null },
        data: { revokedAt: new Date() },
      });
      throw new AppError('UNAUTHENTICATED', 'Sign in to continue.');
    }
    if (row.expiresAt < new Date()) {
      throw new AppError(
        'TOKEN_EXPIRED',
        'Your session has expired. Sign in again.',
      );
    }
    if (row.user.status === 'BLOCKED' || row.user.status === 'DELETED') {
      throw new AppError(
        'ACCOUNT_BLOCKED',
        'This account is no longer active.',
      );
    }
    const next = await this.issue(row.userId, row.family);
    const nextRow = await this.prisma.refreshToken.findUnique({
      where: { tokenHash: sha256(next.refreshToken) },
      select: { id: true },
    });
    await this.prisma.refreshToken.update({
      where: { id: row.id },
      data: { revokedAt: new Date(), replacedBy: nextRow?.id },
    });
    return next;
  }

  async revoke(refreshToken: string): Promise<void> {
    await this.prisma.refreshToken.updateMany({
      where: { tokenHash: sha256(refreshToken), revokedAt: null },
      data: { revokedAt: new Date() },
    });
  }

  async revokeAll(userId: string): Promise<void> {
    await this.prisma.refreshToken.updateMany({
      where: { userId, revokedAt: null },
      data: { revokedAt: new Date() },
    });
  }
}
