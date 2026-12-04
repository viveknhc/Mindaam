import { z } from 'zod';

/** Indian mobile numbers in E.164: +91 followed by 10 digits starting 6-9. */
export const phoneSchema = z
  .string()
  .trim()
  .transform((v) => v.replace(/[\s-]/g, ''))
  .transform((v) => (/^[6-9]\d{9}$/.test(v) ? `+91${v}` : v))
  .refine(
    (v) => /^\+91[6-9]\d{9}$/.test(v),
    'Enter a valid 10-digit Indian mobile number',
  );

export const emailSchema = z
  .string()
  .trim()
  .toLowerCase()
  .email('Enter a valid email address');
export const codeSchema = z.string().regex(/^\d{6}$/, 'The code has 6 digits');

export const PhoneRequest = z.object({ phone: phoneSchema });
export const PhoneVerify = z.object({ phone: phoneSchema, code: codeSchema });
export const EmailRequest = z.object({ email: emailSchema });
export const EmailVerify = z.object({ email: emailSchema, code: codeSchema });
export const RefreshBody = z.object({ refreshToken: z.string().min(20) });
