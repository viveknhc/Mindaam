import { z } from 'zod';

export const LANGUAGES = ['en', 'ml', 'ta', 'te', 'kn', 'hi'] as const;
export const CURRENT_TERMS_VERSION = '2026-12-01';

export const ProfileUpdate = z
  .object({
    name: z
      .string()
      .trim()
      .min(2, 'Name is too short')
      .max(40, 'Name is too long'),
    dateOfBirth: z
      .string()
      .regex(/^\d{4}-\d{2}-\d{2}$/, 'Use YYYY-MM-DD')
      .transform((v) => new Date(`${v}T00:00:00Z`)),
    languages: z
      .array(z.enum(LANGUAGES))
      .min(1, 'Pick at least one language')
      .max(6),
    bio: z.string().trim().max(300).optional(),
    photoUrls: z.array(z.string().max(500)).max(6).optional(),
  })
  .partial()
  .refine((v) => Object.keys(v).length > 0, 'Send at least one field');

export const GenderBody = z.object({ gender: z.enum(['MALE', 'FEMALE']) });

export const ConsentBody = z.object({
  ageConfirmed: z.literal(true, {
    errorMap: () => ({ message: 'You must confirm you are 18 or older' }),
  }),
  termsVersion: z.string().min(1),
});

export const DeviceBody = z.object({
  platform: z.enum(['IOS', 'ANDROID']),
  pushToken: z.string().max(4096).optional(),
  voipToken: z.string().max(4096).optional(),
  appVersion: z.string().max(40).optional(),
});

export const NotificationPrefsBody = z
  .object({
    missedCalls: z.boolean(),
    payouts: z.boolean(),
    offers: z.boolean(),
    verification: z.boolean(),
  })
  .partial();
