import { Injectable, Logger } from '@nestjs/common';
import { AppError } from '../common/errors';
import { PushService } from '../notifications/push.service';
import { PrismaService } from '../prisma/prisma.service';
import { PresenceService } from '../presence/presence.service';
import { StorageService } from '../storage/storage.service';

const keyOwnedBy = (key: string, userId: string) =>
  key.startsWith(`private/verification/${userId}/`);

/**
 * Host identity verification: a live selfie plus an ID document, reviewed by
 * an admin. ID files are deleted as soon as a decision is made.
 */
@Injectable()
export class VerificationService {
  private readonly logger = new Logger('Verification');

  constructor(
    private readonly prisma: PrismaService,
    private readonly storage: StorageService,
    private readonly presence: PresenceService,
    private readonly push: PushService,
  ) {}

  async status(userId: string) {
    const h = await this.prisma.hostProfile.findUnique({ where: { userId } });
    if (!h)
      throw new AppError(
        'NOT_A_HOST',
        'Only hosts have a verification status.',
      );
    return {
      status: h.verificationStatus,
      submittedAt: h.submittedAt,
      reviewedAt: h.reviewedAt,
      rejectionReason: h.rejectionReason,
    };
  }

  async submit(userId: string, selfieKey: string, idDocumentKey: string) {
    const h = await this.prisma.hostProfile.findUnique({ where: { userId } });
    if (!h)
      throw new AppError('NOT_A_HOST', 'Only hosts can submit verification.');
    if (h.verificationStatus === 'APPROVED')
      throw new AppError('CONFLICT', 'You are already verified.');
    if (h.verificationStatus === 'PENDING')
      throw new AppError(
        'CONFLICT',
        'Your verification is already under review.',
      );
    if (!keyOwnedBy(selfieKey, userId) || !keyOwnedBy(idDocumentKey, userId)) {
      throw new AppError(
        'VALIDATION_FAILED',
        'Upload your selfie and ID first.',
      );
    }
    await this.prisma.hostProfile.update({
      where: { userId },
      data: {
        verificationStatus: 'PENDING',
        selfieKey,
        idDocumentKey,
        submittedAt: new Date(),
        rejectionReason: null,
      },
    });
    return this.status(userId);
  }

  // ---- admin side ----

  async queue() {
    const rows = await this.prisma.hostProfile.findMany({
      where: { verificationStatus: 'PENDING' },
      orderBy: { submittedAt: 'asc' },
      include: {
        user: {
          select: {
            id: true,
            name: true,
            dateOfBirth: true,
            phone: true,
            photoUrls: true,
            languages: true,
          },
        },
      },
    });
    return Promise.all(
      rows.map(async (r) => ({
        userId: r.userId,
        name: r.user.name,
        phone: r.user.phone,
        dateOfBirth: r.user.dateOfBirth,
        languages: r.user.languages,
        submittedAt: r.submittedAt,
        selfieUrl: r.selfieKey ? await this.storage.readUrl(r.selfieKey) : null,
        idDocumentUrl: r.idDocumentKey
          ? await this.storage.readUrl(r.idDocumentKey)
          : null,
        photoUrls: r.user.photoUrls,
      })),
    );
  }

  async decide(
    userId: string,
    adminId: string,
    decision: 'APPROVED' | 'REJECTED',
    reason?: string,
  ): Promise<void> {
    const h = await this.prisma.hostProfile.findUnique({ where: { userId } });
    if (!h || h.verificationStatus !== 'PENDING')
      throw new AppError(
        'CONFLICT',
        'This verification is not waiting for review.',
      );
    if (decision === 'REJECTED' && !reason)
      throw new AppError(
        'VALIDATION_FAILED',
        'Give a reason so she knows what to fix.',
      );
    await this.prisma.hostProfile.update({
      where: { userId },
      data: {
        verificationStatus: decision,
        reviewedAt: new Date(),
        reviewedBy: adminId,
        rejectionReason: decision === 'REJECTED' ? reason : null,
        selfieKey: null,
        idDocumentKey: null,
      },
    });
    for (const key of [h.selfieKey, h.idDocumentKey]) {
      if (key)
        await this.storage
          .delete(key)
          .catch((err: unknown) =>
            this.logger.error({ err, key }, 'delete failed'),
          );
    }
    if (decision === 'REJECTED') await this.presence.forceOffline(userId);
    await this.push.verificationResult(userId, decision, reason);
  }
}
