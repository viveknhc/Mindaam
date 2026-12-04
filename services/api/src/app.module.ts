import { randomUUID } from 'node:crypto';
import { Module } from '@nestjs/common';
import { LoggerModule } from 'nestjs-pino';
import { AuthModule } from './auth/auth.module';
import { AppConfigModule } from './config/config.module';
import { validateEnv } from './config/env';
import { DomainModule } from './domain.module';
import { HealthController } from './health/health.controller';
import { PrismaModule } from './prisma/prisma.module';
import { RedisModule } from './redis/redis.module';
import { StorageModule } from './storage/storage.module';

const env = validateEnv(process.env);

@Module({
  imports: [
    AppConfigModule,
    LoggerModule.forRoot({
      pinoHttp: {
        level: env.LOG_LEVEL,
        genReqId: (req, res) => {
          const existing = req.headers['x-request-id'];
          const id =
            typeof existing === 'string' && existing.length < 100
              ? existing
              : randomUUID();
          res.setHeader('x-request-id', id);
          return id;
        },
        redact: [
          'req.headers.authorization',
          'req.headers.cookie',
          'req.body.password',
          'req.body.code',
          'req.body.proof',
        ],
        transport:
          env.NODE_ENV === 'development'
            ? { target: 'pino-pretty', options: { singleLine: true } }
            : undefined,
        autoLogging: {
          ignore: (req) => req.url?.startsWith('/health') ?? false,
        },
      },
    }),
    PrismaModule,
    RedisModule,
    StorageModule,
    AuthModule,
    DomainModule,
  ],
  controllers: [HealthController],
})
export class AppModule {}
