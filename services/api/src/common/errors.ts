import { HttpStatus } from '@nestjs/common';

/**
 * Stable error codes the mobile app and admin panel branch on.
 * Never change an existing code's meaning; add a new one instead.
 */
export const ErrorCodes = {
  VALIDATION_FAILED: HttpStatus.BAD_REQUEST,
  UNAUTHENTICATED: HttpStatus.UNAUTHORIZED,
  TOKEN_EXPIRED: HttpStatus.UNAUTHORIZED,
  FORBIDDEN: HttpStatus.FORBIDDEN,
  NOT_FOUND: HttpStatus.NOT_FOUND,
  CONFLICT: HttpStatus.CONFLICT,
  RATE_LIMITED: HttpStatus.TOO_MANY_REQUESTS,

  OTP_INVALID: HttpStatus.BAD_REQUEST,
  OTP_EXPIRED: HttpStatus.BAD_REQUEST,
  ACCOUNT_SUSPENDED: HttpStatus.FORBIDDEN,
  ACCOUNT_BLOCKED: HttpStatus.FORBIDDEN,
  GENDER_LOCKED: HttpStatus.CONFLICT,
  PROFILE_INCOMPLETE: HttpStatus.FORBIDDEN,
  UNDER_AGE: HttpStatus.FORBIDDEN,

  HOST_NOT_VERIFIED: HttpStatus.FORBIDDEN,
  HOST_OFFLINE: HttpStatus.CONFLICT,
  HOST_BUSY: HttpStatus.CONFLICT,
  CALLER_BUSY: HttpStatus.CONFLICT,
  NOT_A_CALLER: HttpStatus.FORBIDDEN,
  NOT_A_HOST: HttpStatus.FORBIDDEN,
  BLOCKED_USER: HttpStatus.FORBIDDEN,
  CALL_NOT_ACTIVE: HttpStatus.CONFLICT,

  INSUFFICIENT_COINS: HttpStatus.PAYMENT_REQUIRED,
  PURCHASE_INVALID: HttpStatus.BAD_REQUEST,
  PURCHASE_ALREADY_CREDITED: HttpStatus.CONFLICT,
  BELOW_MIN_WITHDRAWAL: HttpStatus.BAD_REQUEST,
  INSUFFICIENT_EARNINGS: HttpStatus.BAD_REQUEST,
  PAYOUT_ACCOUNT_MISSING: HttpStatus.BAD_REQUEST,
  PAYOUT_PENDING: HttpStatus.CONFLICT,

  INTERNAL: HttpStatus.INTERNAL_SERVER_ERROR,
} as const;

export type ErrorCode = keyof typeof ErrorCodes;

export class AppError extends Error {
  readonly status: number;

  constructor(
    readonly code: ErrorCode,
    message: string,
    readonly details?: unknown,
  ) {
    super(message);
    this.name = 'AppError';
    this.status = ErrorCodes[code];
  }
}
