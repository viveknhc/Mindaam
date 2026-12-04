export const MIN_AGE = 18;

/** Whole years between dateOfBirth and `now`, using calendar dates. */
export function ageOn(dateOfBirth: Date, now: Date = new Date()): number {
  let age = now.getUTCFullYear() - dateOfBirth.getUTCFullYear();
  const m = now.getUTCMonth() - dateOfBirth.getUTCMonth();
  if (m < 0 || (m === 0 && now.getUTCDate() < dateOfBirth.getUTCDate())) age--;
  return age;
}

export function isAdult(dateOfBirth: Date, now: Date = new Date()): boolean {
  return ageOn(dateOfBirth, now) >= MIN_AGE;
}
