/**
 * Seeds pricing and coin packs (all environments) and, outside production,
 * demo accounts for local testing and Playwright E2E:
 *   caller:  +919000000001  (male, 500 coins)
 *   host:    +919000000002  (female, verified)
 *   pending: +919000000003  (female, verification pending)
 * OTP codes are printed in the API log (OTP_PROVIDER=console).
 */
import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

const PACKS = [
  {
    id: 'starter',
    name: 'Starter',
    coins: 100,
    pricePaise: 9900,
    sortOrder: 1,
  },
  { id: 'basic', name: 'Basic', coins: 320, pricePaise: 29900, sortOrder: 2 },
  {
    id: 'popular',
    name: 'Popular',
    coins: 680,
    pricePaise: 59900,
    sortOrder: 3,
    highlighted: true,
  },
  { id: 'value', name: 'Value', coins: 1800, pricePaise: 149900, sortOrder: 4 },
];

async function main(): Promise<void> {
  await prisma.pricingConfig.upsert({
    where: { id: 'current' },
    create: { id: 'current' },
    update: {},
  });
  for (const p of PACKS) {
    const data = {
      ...p,
      highlighted: p.highlighted ?? false,
      appleProductId: `com.mindaam.app.coins.${p.id}`,
      googleProductId: `coins_${p.id}`,
    };
    await prisma.coinPack.upsert({
      where: { id: p.id },
      create: data,
      update: data,
    });
  }

  if (process.env.NODE_ENV === 'production') return;

  const now = new Date();
  const caller = await prisma.user.upsert({
    where: { phone: '+919000000001' },
    create: {
      phone: '+919000000001',
      gender: 'MALE',
      name: 'Arjun',
      dateOfBirth: new Date('1995-05-10T00:00:00Z'),
      languages: ['ml', 'en'],
      ageConfirmedAt: now,
      termsAcceptedAt: now,
      termsVersion: '2026-12-01',
      wallet: { create: { coinBalance: 0 } },
      notificationPrefs: { create: {} },
    },
    update: {},
  });
  const hasDemoCoins = await prisma.ledgerEntry.findFirst({
    where: { userId: caller.id, note: 'Demo coins' },
  });
  if (!hasDemoCoins) {
    await prisma.$transaction([
      prisma.ledgerEntry.create({
        data: {
          userId: caller.id,
          type: 'ADJUSTMENT',
          coins: 500,
          note: 'Demo coins',
        },
      }),
      prisma.wallet.update({
        where: { userId: caller.id },
        data: { coinBalance: { increment: 500 } },
      }),
    ]);
  }

  await prisma.user.upsert({
    where: { phone: '+919000000002' },
    create: {
      phone: '+919000000002',
      gender: 'FEMALE',
      name: 'Meera',
      dateOfBirth: new Date('1998-08-21T00:00:00Z'),
      languages: ['ml', 'en', 'ta'],
      bio: 'Love music, movies and long chats.',
      ageConfirmedAt: now,
      termsAcceptedAt: now,
      termsVersion: '2026-12-01',
      wallet: { create: {} },
      notificationPrefs: { create: {} },
      host: { create: { verificationStatus: 'APPROVED', reviewedAt: now } },
    },
    update: {},
  });

  await prisma.user.upsert({
    where: { phone: '+919000000003' },
    create: {
      phone: '+919000000003',
      gender: 'FEMALE',
      name: 'Anjali',
      dateOfBirth: new Date('1999-02-14T00:00:00Z'),
      languages: ['ml'],
      ageConfirmedAt: now,
      termsAcceptedAt: now,
      termsVersion: '2026-12-01',
      wallet: { create: {} },
      notificationPrefs: { create: {} },
      host: {
        create: {
          verificationStatus: 'PENDING',
          submittedAt: now,
          selfieKey: 'private/verification/demo/selfie.jpg',
          idDocumentKey: 'private/verification/demo/id.jpg',
        },
      },
    },
    update: {},
  });
}

main()
  .then(() => prisma.$disconnect())
  .catch(async (e) => {
    console.error(e);
    await prisma.$disconnect();
    process.exit(1);
  });
