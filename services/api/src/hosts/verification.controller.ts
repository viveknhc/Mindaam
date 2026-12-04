import { Body, Controller, Get, Post } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { z } from 'zod';
import { type AuthUser, CurrentUser } from '../auth/auth.guard';
import { ZodPipe } from '../common/zod.pipe';
import { VerificationService } from './verification.service';

const SubmitBody = z.object({
  selfieKey: z.string().min(10).max(300),
  idDocumentKey: z.string().min(10).max(300),
});

@ApiTags('verification')
@ApiBearerAuth()
@Controller('verification')
export class VerificationController {
  constructor(private readonly verification: VerificationService) {}

  @Get()
  status(@CurrentUser() user: AuthUser) {
    return this.verification.status(user.id);
  }

  @Post()
  submit(
    @CurrentUser() user: AuthUser,
    @Body(new ZodPipe(SubmitBody)) body: z.infer<typeof SubmitBody>,
  ) {
    return this.verification.submit(
      user.id,
      body.selfieKey,
      body.idDocumentKey,
    );
  }
}
