import {
  Controller,
  Get,
  HttpCode,
  ServiceUnavailableException,
} from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { Public } from '../auth/auth.guard';
import { PrismaService } from '../prisma/prisma.service';
import { RedisService } from '../redis/redis.service';

@ApiTags('health')
@Public()
@Controller('health')
export class HealthController {
  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
  ) {}

  /** Liveness: the process is up. Never touches dependencies. */
  @Get()
  @HttpCode(200)
  live(): { status: 'ok' } {
    return { status: 'ok' };
  }

  /** Readiness: database and Redis both answer. Load balancers use this. */
  @Get('ready')
  async ready(): Promise<{ status: 'ok'; database: 'up'; redis: 'up' }> {
    const [database, redis] = await Promise.all([
      this.dbUp(),
      this.redis.ping(),
    ]);
    if (!database || !redis) {
      throw new ServiceUnavailableException({
        message: `Not ready: database ${database ? 'up' : 'down'}, redis ${redis ? 'up' : 'down'}`,
      });
    }
    return { status: 'ok', database: 'up', redis: 'up' };
  }

  private async dbUp(): Promise<boolean> {
    try {
      await this.prisma.$queryRaw`SELECT 1`;
      return true;
    } catch {
      return false;
    }
  }
}
