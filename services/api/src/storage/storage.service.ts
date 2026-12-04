import { randomUUID } from 'node:crypto';
import { mkdir, rm, writeFile } from 'node:fs/promises';
import { dirname, join, resolve } from 'node:path';
import { Inject, Injectable } from '@nestjs/common';
import {
  DeleteObjectCommand,
  PutObjectCommand,
  S3Client,
  GetObjectCommand,
} from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { ENV } from '../config/config.module';
import type { Env } from '../config/env';

export type UploadKind = 'profile-photo' | 'selfie' | 'id-document';

const ALLOWED: Record<UploadKind, string[]> = {
  'profile-photo': ['image/jpeg', 'image/png', 'image/webp'],
  selfie: ['image/jpeg', 'image/png'],
  'id-document': ['image/jpeg', 'image/png', 'application/pdf'],
};

export interface UploadTicket {
  key: string;
  uploadUrl: string;
  method: 'PUT';
  headers: Record<string, string>;
  expiresIn: number;
}

/**
 * Files go straight from the phone to storage with a short-lived signed URL,
 * so the API never streams large uploads. Identity documents are stored
 * under a private prefix with server-side encryption and are deleted after
 * the verification decision.
 */
@Injectable()
export class StorageService {
  private readonly s3?: S3Client;

  constructor(@Inject(ENV) private readonly env: Env) {
    if (env.STORAGE_DRIVER === 's3')
      this.s3 = new S3Client({ region: env.S3_REGION });
  }

  isAllowed(kind: UploadKind, contentType: string): boolean {
    return ALLOWED[kind].includes(contentType);
  }

  keyFor(kind: UploadKind, userId: string, contentType: string): string {
    const ext =
      contentType === 'application/pdf' ? 'pdf' : contentType.split('/')[1];
    const prefix =
      kind === 'profile-photo' ? 'public/photos' : 'private/verification';
    return `${prefix}/${userId}/${kind}-${randomUUID()}.${ext}`;
  }

  async createUpload(
    kind: UploadKind,
    userId: string,
    contentType: string,
  ): Promise<UploadTicket> {
    const key = this.keyFor(kind, userId, contentType);
    const expiresIn = 300;
    if (this.s3) {
      const cmd = new PutObjectCommand({
        Bucket: this.env.S3_BUCKET,
        Key: key,
        ContentType: contentType,
        ServerSideEncryption: kind === 'profile-photo' ? undefined : 'aws:kms',
      });
      const uploadUrl = await getSignedUrl(this.s3, cmd, { expiresIn });
      return {
        key,
        uploadUrl,
        method: 'PUT',
        headers: { 'content-type': contentType },
        expiresIn,
      };
    }
    return {
      key,
      uploadUrl: `/uploads/${encodeURIComponent(key)}`,
      method: 'PUT',
      headers: { 'content-type': contentType },
      expiresIn,
    };
  }

  async readUrl(key: string): Promise<string> {
    if (this.s3) {
      return getSignedUrl(
        this.s3,
        new GetObjectCommand({ Bucket: this.env.S3_BUCKET, Key: key }),
        {
          expiresIn: 300,
        },
      );
    }
    return `/uploads/${encodeURIComponent(key)}`;
  }

  /** Local driver only: store bytes uploaded to /uploads/:key. */
  async writeLocal(key: string, body: Buffer): Promise<void> {
    const path = this.localPath(key);
    await mkdir(dirname(path), { recursive: true });
    await writeFile(path, body);
  }

  localPath(key: string): string {
    const root = resolve(this.env.LOCAL_STORAGE_DIR);
    const path = resolve(join(root, key));
    if (!path.startsWith(root)) throw new Error('Invalid storage key');
    return path;
  }

  async delete(key: string): Promise<void> {
    if (this.s3) {
      await this.s3.send(
        new DeleteObjectCommand({ Bucket: this.env.S3_BUCKET, Key: key }),
      );
      return;
    }
    await rm(this.localPath(key), { force: true });
  }
}
