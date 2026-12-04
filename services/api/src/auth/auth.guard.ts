import {
  CanActivate,
  ExecutionContext,
  Injectable,
  SetMetadata,
  createParamDecorator,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import type { Gender, UserStatus } from '@prisma/client';
import { AppError } from '../common/errors';
import { PrismaService } from '../prisma/prisma.service';
import { TokenService } from './token.service';

export interface AuthUser {
  id: string;
  gender: Gender | null;
  status: UserStatus;
}

export const IS_PUBLIC = 'isPublic';
export const Public = () => SetMetadata(IS_PUBLIC, true);

export const CurrentUser = createParamDecorator(
  (_: unknown, ctx: ExecutionContext): AuthUser =>
    ctx.switchToHttp().getRequest<{ user: AuthUser }>().user,
);

export function bearer(header: string | undefined): string | null {
  if (!header) return null;
  const [scheme, token] = header.split(' ');
  return scheme?.toLowerCase() === 'bearer' && token ? token : null;
}

/** Global guard for app users. Admin routes use AdminGuard instead. */
@Injectable()
export class AuthGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly tokens: TokenService,
    private readonly prisma: PrismaService,
  ) {}

  async canActivate(ctx: ExecutionContext): Promise<boolean> {
    const isPublic = this.reflector.getAllAndOverride<boolean>(IS_PUBLIC, [
      ctx.getHandler(),
      ctx.getClass(),
    ]);
    if (isPublic) return true;
    const req = ctx
      .switchToHttp()
      .getRequest<{ headers: Record<string, string>; user?: AuthUser }>();
    const token = bearer(req.headers['authorization']);
    if (!token) throw new AppError('UNAUTHENTICATED', 'Sign in to continue.');
    const claims = this.tokens.verifyAccess(token);
    if (claims.typ !== 'user')
      throw new AppError('FORBIDDEN', 'This token cannot be used here.');
    const user = await this.prisma.user.findUnique({
      where: { id: claims.sub },
      select: { id: true, gender: true, status: true },
    });
    if (!user || user.status === 'DELETED')
      throw new AppError('UNAUTHENTICATED', 'Sign in to continue.');
    if (user.status === 'BLOCKED')
      throw new AppError('ACCOUNT_BLOCKED', 'This account has been blocked.');
    req.user = user;
    return true;
  }
}
