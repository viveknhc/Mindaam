/**
 * Pure billing rules. No database, no clock: every input is passed in, so each
 * rule is unit-tested exhaustively (see billing.rules.spec.ts).
 *
 * How a call is billed:
 *  1. When the host accepts, minute 0 is charged immediately (prepaid).
 *  2. Every 60 seconds after that, the next minute is charged, as long as both
 *     phones are still sending heartbeats.
 *  3. If the caller cannot afford the next minute when it is due, the call ends
 *     (INSUFFICIENT_COINS). The caller is warned during the last paid minute.
 *  4. If either phone stops sending heartbeats for longer than the grace period,
 *     the call ends at the last heartbeat (CONNECTION_LOST). Minutes already
 *     started stay charged.
 *  5. If the call ends within the first 15 seconds because of the host or the
 *     network, the first minute is refunded and the host earns nothing for it.
 */

export const MINUTE_MS = 60_000;
export const SHORT_CALL_REFUND_MS = 15_000;

export type TickDecision =
  | { action: 'wait'; lowBalance: boolean; msUntilCharge: number }
  | { action: 'charge'; lowBalanceAfter: boolean }
  | {
      action: 'end';
      reason: 'CONNECTION_LOST' | 'INSUFFICIENT_COINS';
      endAt: number;
    };

export interface TickInput {
  now: number;
  acceptedAt: number;
  nextChargeAt: number;
  coinBalance: number;
  coinsPerMinute: number;
  callerSeenAt: number | null;
  hostSeenAt: number | null;
  graceMs: number;
}

export function lastSeenBoth(
  input: Pick<TickInput, 'acceptedAt' | 'callerSeenAt' | 'hostSeenAt'>,
): number {
  const caller = Math.max(
    input.callerSeenAt ?? input.acceptedAt,
    input.acceptedAt,
  );
  const host = Math.max(input.hostSeenAt ?? input.acceptedAt, input.acceptedAt);
  return Math.min(caller, host);
}

export function decideTick(input: TickInput): TickDecision {
  if (input.coinsPerMinute <= 0)
    throw new RangeError('coinsPerMinute must be positive');
  const lastSeen = lastSeenBoth(input);
  if (input.now - lastSeen > input.graceMs) {
    return { action: 'end', reason: 'CONNECTION_LOST', endAt: lastSeen };
  }
  if (input.now < input.nextChargeAt) {
    return {
      action: 'wait',
      lowBalance: input.coinBalance < input.coinsPerMinute,
      msUntilCharge: input.nextChargeAt - input.now,
    };
  }
  if (input.coinBalance >= input.coinsPerMinute) {
    return {
      action: 'charge',
      lowBalanceAfter:
        input.coinBalance - input.coinsPerMinute < input.coinsPerMinute,
    };
  }
  return {
    action: 'end',
    reason: 'INSUFFICIENT_COINS',
    endAt: input.nextChargeAt,
  };
}

export function canAffordFirstMinute(
  coinBalance: number,
  coinsPerMinute: number,
): boolean {
  return coinsPerMinute > 0 && coinBalance >= coinsPerMinute;
}

/** Whole minutes a balance pays for at a given rate. */
export function affordableMinutes(
  coinBalance: number,
  coinsPerMinute: number,
): number {
  if (coinsPerMinute <= 0) return 0;
  return Math.max(0, Math.floor(coinBalance / coinsPerMinute));
}

export type EndReason =
  | 'CALLER_HUNG_UP'
  | 'HOST_HUNG_UP'
  | 'INSUFFICIENT_COINS'
  | 'CONNECTION_LOST'
  | 'REPORTED'
  | 'MODERATION'
  | 'SERVER_ERROR';

/** Refund the first minute when a call dies almost immediately through no fault of the caller. */
export function shouldRefundFirstMinute(
  reason: EndReason,
  durationMs: number,
  billedMinutes: number,
): boolean {
  if (billedMinutes !== 1) return false;
  if (durationMs >= SHORT_CALL_REFUND_MS) return false;
  return (
    reason === 'HOST_HUNG_UP' ||
    reason === 'CONNECTION_LOST' ||
    reason === 'SERVER_ERROR'
  );
}

/** Seconds a call lasted, never negative. */
export function callDurationSeconds(
  acceptedAt: number,
  endedAt: number,
): number {
  return Math.max(0, Math.round((endedAt - acceptedAt) / 1000));
}

/** True when what we billed and what the calling SDK measured differ by more than 90 seconds. */
export function isBillingMismatch(
  billedMinutes: number,
  sdkSeconds: number,
): boolean {
  const billedMaxSeconds = billedMinutes * 60;
  const billedMinSeconds = Math.max(0, (billedMinutes - 1) * 60);
  return (
    sdkSeconds > billedMaxSeconds + 90 || sdkSeconds < billedMinSeconds - 90
  );
}
