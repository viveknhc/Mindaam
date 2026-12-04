import {
  Body,
  Controller,
  Get,
  Param,
  Post,
  Put,
  Req,
  Res,
  HttpCode,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import type { Request, Response } from 'express';
import { Inject } from '@nestjs/common';
import { z } from 'zod';
import { type AuthUser, CurrentUser, Public } from '../auth/auth.guard';
import { AppError } from '../common/errors';
import { ZodPipe } from '../common/zod.pipe';
import { ENV } from '../config/config.module';
import type { Env } from '../config/env';
import { StorageService } from './storage.service';

const UploadBody = z.object({
  kind: z.enum(['profile-photo', 'selfie', 'id-document']),
  contentType: z.string(),
});

@ApiTags('uploads')
@Controller()
export class StorageController {
  constructor(
    private readonly storage: StorageService,
    @Inject(ENV) private readonly env: Env,
  ) {}

  @ApiBearerAuth()
  @Post('uploads')
  async create(
    @CurrentUser() user: AuthUser,
    @Body(new ZodPipe(UploadBody)) body: z.infer<typeof UploadBody>,
  ) {
    if (!this.storage.isAllowed(body.kind, body.contentType)) {
      throw new AppError(
        'VALIDATION_FAILED',
        'This file type is not allowed. Use a JPG or PNG image.',
      );
    }
    return this.storage.createUpload(body.kind, user.id, body.contentType);
  }

  /** Local-driver upload target for development and tests. Disabled when STORAGE_DRIVER=s3. */
  @Public()
  @Put('uploads/:key')
  @HttpCode(204)
  async putLocal(
    @Param('key') key: string,
    @Req() req: Request,
  ): Promise<void> {
    if (this.env.STORAGE_DRIVER !== 'local')
      throw new AppError('NOT_FOUND', 'Not found');
    const chunks: Buffer[] = [];
    for await (const chunk of req) chunks.push(chunk as Buffer);
    await this.storage.writeLocal(
      decodeURIComponent(key),
      Buffer.concat(chunks),
    );
  }

  @Public()
  @Get('uploads/:key')
  getLocal(@Param('key') key: string, @Res() res: Response): void {
    if (
      this.env.STORAGE_DRIVER !== 'local' ||
      !decodeURIComponent(key).startsWith('public/')
    ) {
      throw new AppError('NOT_FOUND', 'Not found');
    }
    res.sendFile(this.storage.localPath(decodeURIComponent(key)));
  }
}
