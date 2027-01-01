import { Logger, ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { isIP } from 'node:net';
import helmet from 'helmet';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import type { NextFunction, Request, Response } from 'express';
import { AppModule } from './app.module.js';

async function bootstrap() {
  const app = await NestFactory.create(AppModule, { rawBody: true });
  const port = Number(process.env.PORT ?? 3000);
  const corsOrigins = (process.env.CORS_ORIGINS ?? '')
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean);
  const trustedProxyIp = process.env.TRUSTED_PROXY_IP;
  const requestLogger = new Logger('TripRequests');
  const diagnosticRoutes = new Set([
    'POST /api/v1/trips',
    'GET /api/v1/me/trips',
    'GET /api/v1/me/bookings/sent',
    'GET /api/v1/me/bookings/received',
  ]);

  if (!Number.isInteger(port) || port < 1 || port > 65_535) {
    throw new Error('PORT must be an integer between 1 and 65535.');
  }
  if (corsOrigins.includes('*')) {
    throw new Error('CORS_ORIGINS must contain explicit origins, not "*".');
  }
  if (trustedProxyIp !== undefined && isIP(trustedProxyIp) === 0) {
    throw new Error('TRUSTED_PROXY_IP must be one exact IP address.');
  }
  if (process.env.NODE_ENV === 'production' && !trustedProxyIp) {
    throw new Error('TRUSTED_PROXY_IP is required in production.');
  }

  app.use((request: Request, response: Response, next: NextFunction) => {
    const route = `${request.method} ${request.path}`;
    if (diagnosticRoutes.has(route)) {
      response.once('finish', () => {
        if (response.statusCode >= 400) {
          requestLogger.warn(
            `${route} responded HTTP ${response.statusCode}.`,
          );
        }
      });
    }
    next();
  });

  app.setGlobalPrefix('api/v1');
  app.use(helmet());
  if (trustedProxyIp) {
    app.getHttpAdapter().getInstance().set('trust proxy', trustedProxyIp);
  }
  if (corsOrigins.length > 0) {
    app.enableCors({ origin: corsOrigins });
  }
  app.useGlobalPipes(
    new ValidationPipe({
      transform: true,
      whitelist: true,
      forbidNonWhitelisted: true,
      forbidUnknownValues: true,
      transformOptions: { enableImplicitConversion: false },
    }),
  );
  app.enableShutdownHooks();

  if (process.env.NODE_ENV !== 'production') {
    const openApiConfig = new DocumentBuilder()
      .setTitle('SafarBag API')
      .setDescription('API de la plateforme SafarBag.')
      .setVersion('1.0')
      .build();
    SwaggerModule.setup(
      'docs',
      app,
      SwaggerModule.createDocument(app, openApiConfig),
    );
  }

  await app.listen(port);
}

await bootstrap();
