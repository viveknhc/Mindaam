import type { INestApplication } from '@nestjs/common';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import helmet from 'helmet';
import { AllExceptionsFilter } from './common/http-exception.filter';
import type { Env } from './config/env';

/** Shared by main.ts and integration tests so both run the same pipeline. */
export function configureApp(app: INestApplication, env: Env): void {
  app.use(helmet());
  app.enableCors({
    origin: env.CORS_ORIGINS.length ? env.CORS_ORIGINS : false,
    credentials: true,
  });
  app.useGlobalFilters(new AllExceptionsFilter());

  if (env.ENABLE_API_DOCS && env.NODE_ENV !== 'production') {
    const config = new DocumentBuilder()
      .setTitle('Mindaam API')
      .setDescription('Backend for the Mindaam calling app and admin panel')
      .setVersion('0.1.0')
      .addBearerAuth()
      .build();
    const document = SwaggerModule.createDocument(app, config);
    SwaggerModule.setup('docs', app, document, {
      jsonDocumentUrl: 'docs/openapi.json',
    });
  }
}
