import {
  CanActivate,
  ExecutionContext,
  Inject,
  Injectable,
  Logger,
  OnApplicationBootstrap,
  SetMetadata,
  createParamDecorator,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import type { AdminRole } from '@prisma/client';
import { compare, hash } from 'bcryptjs';
import { bearer } from '../auth/auth.guard';
import { TokenService } from '../auth/token.service';
import { AppError } from '../common/errors';
import { ENV } from '../config/config.module';
import type { Env } from '../config/env';
import { PrismaService } from '../prisma/prisma.service';
import { RedisService } from '../redis/redis.service';

export interface AdminPrincipal {
  id: string;
  role: AdminRole;
}

export const ADMIN_ROLES = 'adminRoles';
/** Restrict an admin route. SUPER_ADMIN always passes. */
export const Roles = (...roles: AdminRole[]) => SetMetadata(ADMIN_ROLES, roles);

export const CurrentAdmin = createParamDecorator(
  (_: unknown, ctx: ExecutionContext): AdminPrincipal =>
    ctx.switchToHttp().getRequest<{ admin: AdminPrincipal }>().admin,
);

@Injectable()
export class AdminGuard implements CanActivate {
  constructor(
    private readonly tokens: TokenService,
    private readonly reflector: Reflector,
    private readonly prisma: PrismaService,
  ) {}

  async canActivate(ctx: ExecutionContext): Promise<boolean> {
    const req = ctx.switchToHttp().getRequest<{
      headers: Record<string, string>;
      admin?: AdminPrincipal;
    }>();
    const token = bearer(req.headers['authorization']);
    if (!token)
      throw new AppError('UNAUTHENTICATED', 'Sign in to the admin panel.');
    const claims = this.tokens.verifyAccess(token);
    if (claims.typ !== 'admin')
      throw new AppError('FORBIDDEN', 'Admin access only.');
    const admin = await this.prisma.adminUser.findUnique({
      where: { id: claims.sub },
    });
    if (!admin || !admin.active)
      throw new AppError('UNAUTHENTICATED', 'Sign in to the admin panel.');
    const allowed = this.reflector.getAllAndOverride<AdminRole[] | undefined>(
      ADMIN_ROLES,
      [ctx.getHandler(), ctx.getClass()],
    );
    if (
      allowed?.length &&
      admin.role !== 'SUPER_ADMIN' &&
      !allowed.includes(admin.role)
    ) {
      throw new AppError('FORBIDDEN', 'Your role cannot do this.');
    }
    req.admin = { id: admin.id, role: admin.role };
    return true;
  }
}

@Injectable()
export class AdminAuthService implements OnApplicationBootstrap {
  private readonly logger = new Logger('AdminAuth');
  private dummyHash?: string;

  constructor(
    private readonly prisma: PrismaService,
    private readonly tokens: TokenService,
    private readonly redis: RedisService,
    @Inject(ENV) private readonly env: Env,
  ) {}

  /** Create the first SUPER_ADMIN from env when there are no admins yet. */
  async onApplicationBootstrap(): Promise<void> {
    const { ADMIN_BOOTSTRAP_EMAIL: email, ADMIN_BOOTSTRAP_PASSWORD: password } =
      this.env;
    if (!email || !password) return;
    if ((await this.prisma.adminUser.count()) > 0) return;
    await this.prisma.adminUser.create({
      data: {
        email: email.toLowerCase(),
        name: 'Owner',
        role: 'SUPER_ADMIN',
        passwordHash: await hash(password, 12),
      },
    });
    this.logger.log(`Bootstrap super admin created: ${email}`);
  }

  async login(email: string, password: string, ip: string) {
    if (!(await this.redis.allow(`admin-login:${ip}`, 10, 900))) {
      throw new AppError(
        'RATE_LIMITED',
        'Too many sign-in attempts. Wait 15 minutes.',
      );
    }
    const admin = await this.prisma.adminUser.findUnique({
      where: { email: email.toLowerCase() },
    });
    // Compare against a dummy hash when the account does not exist, so timing does not reveal valid emails.
    this.dummyHash ??= await hash('not-a-real-password', 12);
    const ok = await compare(password, admin?.passwordHash ?? this.dummyHash);
    if (!admin || !admin.active || !ok)
      throw new AppError('UNAUTHENTICATED', 'Email or password is wrong.');
    await this.prisma.adminUser.update({
      where: { id: admin.id },
      data: { lastLoginAt: new Date() },
    });
    return {
      accessToken: this.tokens.signAccess({
        sub: admin.id,
        typ: 'admin',
        role: admin.role,
      }),
      admin: {
        id: admin.id,
        email: admin.email,
        name: admin.name,
        role: admin.role,
      },
    };
  }

  async createAdmin(input: {
    email: string;
    name: string;
    role: AdminRole;
    password: string;
  }) {
    const a = await this.prisma.adminUser.create({
      data: {
        email: input.email.toLowerCase(),
        name: input.name,
        role: input.role,
        passwordHash: await hash(input.password, 12),
      },
    });
    return { id: a.id, email: a.email, name: a.name, role: a.role };
  }
}
