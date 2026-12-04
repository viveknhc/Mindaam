/**
 * Host earning rules (pure, fully unit-tested).
 *
 * Online-time bonus: for each FULL hour of one online session, the host earns
 * the hourly bonus, but only if she answered at least the minimum share of
 * the calls offered to her in that session. A session where nobody called
 * still qualifies, because she was available.
 */
export const HOUR_MS = 3_600_000;

export function answerRate(offered: number, answered: number): number {
  if (offered <= 0) return 1;
  return Math.min(1, answered / offered);
}

export function onlineBonusPaise(input: {
  onlineMs: number;
  callsOffered: number;
  callsAnswered: number;
  bonusPaisePerHour: number;
  minAnswerRate: number;
}): number {
  if (input.onlineMs <= 0 || input.bonusPaisePerHour <= 0) return 0;
  if (answerRate(input.callsOffered, input.callsAnswered) < input.minAnswerRate)
    return 0;
  return Math.floor(input.onlineMs / HOUR_MS) * input.bonusPaisePerHour;
}

/** Tax deducted at source on a withdrawal, rounded to the nearest paisa. */
export function tdsPaise(amountPaise: number, tdsPercent: number): number {
  if (tdsPercent <= 0) return 0;
  return Math.round((amountPaise * tdsPercent) / 100);
}

export function formatRupees(paise: number): string {
  return (paise / 100).toLocaleString('en-IN', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
  });
}

/** Start of "today" in India (IST, UTC+5:30), as a UTC Date. */
export function startOfIstDay(now: Date = new Date()): Date {
  const IST_OFFSET_MS = 330 * 60_000;
  const ist = new Date(now.getTime() + IST_OFFSET_MS);
  ist.setUTCHours(0, 0, 0, 0);
  return new Date(ist.getTime() - IST_OFFSET_MS);
}

/** Monday 00:00 IST of the current week, as a UTC Date. */
export function startOfIstWeek(now: Date = new Date()): Date {
  const day = startOfIstDay(now);
  const IST_OFFSET_MS = 330 * 60_000;
  const weekday = new Date(day.getTime() + IST_OFFSET_MS).getUTCDay(); // 0 = Sunday
  const back = (weekday + 6) % 7;
  return new Date(day.getTime() - back * 86_400_000);
}
