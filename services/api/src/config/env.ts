import { z } from 'zod';

const bool = z.enum(['true', 'false']).transform((v) => v === 'true');

/**
 * Every environment variable the API reads. The app refuses to start if any
 * value is missing or malformed, so a bad deploy fails fast instead of at the
 * first request.
 */
export const envSchema = z.object({
  NODE_ENV: z
    .enum(['development', 'test', 'staging', 'production'])
    .default('development'),
  PORT: z.coerce.number().int().min(1).max(65535).default(3000),
  LOG_LEVEL: z
    .enum(['fatal', 'error', 'warn', 'info', 'debug', 'trace', 'silent'])
    .default('info'),
  DATABASE_URL: z
    .string()
    .refine((v) => /^postgres(ql)?:\/\//.test(v), 'must be a postgres:// URL'),
  REDIS_URL: z
    .string()
    .refine((v) => /^rediss?:\/\//.test(v), 'must be a redis:// URL'),
  CORS_ORIGINS: z
    .string()
    .default('')
    .transform((v) =>
      v
        .split(',')
        .map((s) => s.trim())
        .filter(Boolean),
    ),
  ENABLE_API_DOCS: bool.default('true'),

  // Auth
  JWT_ACCESS_SECRET: z.string().min(32),
  JWT_REFRESH_SECRET: z.string().min(32),
  JWT_ACCESS_TTL_SECONDS: z.coerce.number().int().positive().default(900),
  JWT_REFRESH_TTL_DAYS: z.coerce.number().int().positive().default(30),
  OTP_PROVIDER: z.enum(['console', 'msg91']).default('console'),
  MSG91_AUTH_KEY: z.string().optional(),
  MSG91_TEMPLATE_ID: z.string().optional(),
  /** Development only: every OTP issued is this code. Refused outside NODE_ENV=development. */
  DEV_FIXED_OTP: z
    .string()
    .regex(/^\d{6}$/, 'must be 6 digits')
    .optional(),

  // Calling (Agora)
  AGORA_APP_ID: z.string().default('dev-agora-app-id'),
  AGORA_APP_CERTIFICATE: z.string().default('dev-agora-certificate'),
  CALL_RING_TIMEOUT_SECONDS: z.coerce.number().int().positive().default(30),
  CALL_HEARTBEAT_GRACE_SECONDS: z.coerce.number().int().positive().default(20),
  BILLING_TICK_INTERVAL_MS: z.coerce.number().int().positive().default(5000),
  BILLING_ENABLED: bool.default('true'),

  // Storage
  STORAGE_DRIVER: z.enum(['local', 's3']).default('local'),
  S3_BUCKET: z.string().optional(),
  S3_REGION: z.string().default('ap-south-1'),
  LOCAL_STORAGE_DIR: z.string().default('./.uploads'),

  // In-app purchases
  APPLE_BUNDLE_ID: z.string().default('com.mindaam.app'),
  APPLE_IAP_ENV: z.enum(['sandbox', 'production']).default('sandbox'),
  APPLE_ISSUER_ID: z.string().optional(),
  APPLE_KEY_ID: z.string().optional(),
  APPLE_PRIVATE_KEY: z.string().optional(),
  GOOGLE_PACKAGE_NAME: z.string().default('com.mindaam.app'),
  GOOGLE_SERVICE_ACCOUNT_JSON: z.string().optional(),
  IAP_VERIFY_MODE: z.enum(['real', 'fake']).default('fake'),

  AGORA_WEBHOOK_SECRET: z.string().optional(),
  APPLE_ROOT_CERTS_DIR: z.string().optional(),

  // Push
  PUSH_DRIVER: z.enum(['log', 'fcm']).default('log'),
  FCM_SERVICE_ACCOUNT_JSON: z.string().optional(),
  FCM_PROJECT_ID: z.string().optional(),
  APNS_KEY_ID: z.string().optional(),
  APNS_TEAM_ID: z.string().optional(),
  APNS_PRIVATE_KEY: z.string().optional(),
  APNS_ENV: z.enum(['sandbox', 'production']).default('sandbox'),

  // Personal data encryption (bank account, PAN). 32 bytes, hex.
  PII_ENCRYPTION_KEY: z
    .string()
    .regex(/^[0-9a-f]{64}$/i, 'must be 64 hex characters')
    .default('0'.repeat(64)),
  SUPPORT_EMAIL: z.string().email().default('support@mindaam.app'),

  // Payouts
  PAYOUT_DRIVER: z.enum(['manual', 'razorpayx']).default('manual'),
  RAZORPAYX_KEY_ID: z.string().optional(),
  RAZORPAYX_KEY_SECRET: z.string().optional(),
  RAZORPAYX_ACCOUNT_NUMBER: z.string().optional(),

  // Moderation
  MODERATION_DRIVER: z.enum(['none', 'rekognition']).default('none'),

  // Admin bootstrap
  ADMIN_BOOTSTRAP_EMAIL: z.string().email().optional(),
  ADMIN_BOOTSTRAP_PASSWORD: z.string().min(12).optional(),
});

export type Env = z.infer<typeof envSchema>;

export function validateEnv(raw: Record<string, unknown>): Env {
  const parsed = envSchema.safeParse(raw);
  if (!parsed.success) {
    const problems = parsed.error.issues
      .map((i) => `  - ${i.path.join('.')}: ${i.message}`)
      .join('\n');
    throw new Error(`Invalid environment configuration:\n${problems}`);
  }
  const env = parsed.data;
  if (env.OTP_PROVIDER === 'msg91' && !env.MSG91_AUTH_KEY) {
    throw new Error(
      'Invalid environment configuration:\n  - MSG91_AUTH_KEY: required when OTP_PROVIDER=msg91',
    );
  }
  if (env.DEV_FIXED_OTP && env.NODE_ENV !== 'development') {
    throw new Error(
      'Invalid environment configuration:\n  - DEV_FIXED_OTP: only allowed when NODE_ENV=development',
    );
  }
  if (
    env.NODE_ENV === 'production' &&
    (env.OTP_PROVIDER === 'console' ||
      env.IAP_VERIFY_MODE === 'fake' ||
      /^0+$/.test(env.PII_ENCRYPTION_KEY))
  ) {
    throw new Error(
      'Invalid environment configuration:\n  - production cannot use OTP_PROVIDER=console, IAP_VERIFY_MODE=fake or the default PII_ENCRYPTION_KEY',
    );
  }
  return env;
}
