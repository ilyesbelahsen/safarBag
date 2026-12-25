import 'dotenv/config';
import { ValidationPipe } from '@nestjs/common';
import { Test, TestingModule } from '@nestjs/testing';
import { PrismaService } from '../src/prisma/prisma.service.js';
import { AppModule } from '../src/app.module.js';
import { OtpEmailService } from '../src/auth/otp-email.service.js';
import { createHmac, randomBytes, randomUUID } from 'node:crypto';
import request from 'supertest';
import type { App } from 'supertest/types.js';

describe('Authentication flow (PostgreSQL)', () => {
  let app: import('@nestjs/common').INestApplication<App> | undefined;
  let prisma: PrismaService | undefined;
  let sentCode: string | undefined;
  let emails: string[] = [];
  const sentEmails: string[] = [];
  const userIds: string[] = [];
  let emailKeys: string[] = [];
  let ipKey: string | undefined;
  const hashSecret = process.env.AUTH_HASH_SECRET;
  const forwardedIp = `2001:db8::${randomBytes(8).toString('hex')}`;
  const delivery = {
    sendLoginCode: vi.fn(async (email: string, code: string) => {
      sentEmails.push(email);
      sentCode = code;
    }),
  };

  beforeAll(async () => {
    if (!process.env.DATABASE_URL || !hashSecret) {
      throw new Error(
        'DATABASE_URL and AUTH_HASH_SECRET are required for authentication integration tests.',
      );
    }

    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    })
      .overrideProvider(OtpEmailService)
      .useValue(delivery)
      .compile();

    app = moduleFixture.createNestApplication();
    app.setGlobalPrefix('api/v1');
    app.useGlobalPipes(
      new ValidationPipe({
        transform: true,
        whitelist: true,
        forbidNonWhitelisted: true,
        forbidUnknownValues: true,
        transformOptions: { enableImplicitConversion: false },
      }),
    );
    app.getHttpAdapter().getInstance().set('trust proxy', true);
    await app.init();
    prisma = app.get(PrismaService);

    ipKey = createHmac('sha256', hashSecret)
      .update(`ip:${forwardedIp}`)
      .digest('hex');
  });

  afterAll(async () => {
    if (prisma) {
      await prisma.$transaction(async (transaction) => {
        await transaction.refreshToken.deleteMany({
          where: { userId: { in: userIds } },
        });
        await transaction.emailOtp.deleteMany({
          where: { emailKey: { in: emailKeys } },
        });
        await transaction.otpSendEvent.deleteMany({
          where: {
            OR: [
              { emailKey: { in: emailKeys } },
              ...(ipKey ? [{ ipKey }] : []),
            ],
          },
        });
        await transaction.user.deleteMany({
          where: { email: { in: emails } },
        });
      });
      await app?.close();
    }
  });

  it('verifies an email code, protects /me, rotates refresh tokens and limits attempts', async () => {
    const httpApp = app;
    const database = prisma;
    if (!httpApp || !database) {
      throw new Error(
        'The authentication integration test app was not initialized.',
      );
    }

    const firstEmail = `safarbag-${randomUUID()}@example.com`;
    const secondEmail = `safarbag-${randomUUID()}@example.com`;
    emails = [firstEmail, secondEmail];
    emailKeys = emails.map((email) =>
      createHmac('sha256', hashSecret!).update(`email:${email}`).digest('hex'),
    );

    const sendCode = (email: string) =>
      request(httpApp.getHttpServer())
        .post('/api/v1/auth/otp/request')
        .set('X-Forwarded-For', forwardedIp)
        .send({ email });

    await sendCode(firstEmail).expect(200).expect({
      message: 'If the address can receive e-mail, a login code has been sent.',
    });
    expect(delivery.sendLoginCode).toHaveBeenCalledTimes(1);
    expect(sentEmails[0]).toBe(firstEmail);
    const firstCode = sentCode;
    expect(firstCode).toMatch(/^\d{6}$/);

    await sendCode(firstEmail).expect(429);

    const loginResponse = await request(httpApp.getHttpServer())
      .post('/api/v1/auth/otp/verify')
      .send({ email: firstEmail, code: firstCode })
      .expect(200);
    expect(loginResponse.body).toMatchObject({
      tokenType: 'Bearer',
      expiresIn: 900,
      user: { email: firstEmail },
    });
    expect(loginResponse.body.user.identityStatus).toBeUndefined();

    const account = await database.user.findUniqueOrThrow({
      where: { email: firstEmail },
    });
    userIds.push(account.id);
    expect(account.identityStatus).toBe('UNVERIFIED');
    const otp = await database.emailOtp.findFirstOrThrow({
      where: { emailKey: emailKeys[0] },
      orderBy: { createdAt: 'desc' },
    });
    expect(otp.codeHash).not.toBe(firstCode);
    expect(otp.consumedAt).not.toBeNull();
    expect(otp.expiresAt.getTime() - Date.now()).toBeGreaterThan(
      9 * 60 * 1_000,
    );
    expect(otp.expiresAt.getTime() - Date.now()).toBeLessThanOrEqual(
      10 * 60 * 1_000,
    );

    await request(httpApp.getHttpServer()).get('/api/v1/me').expect(401);
    await request(httpApp.getHttpServer())
      .get('/api/v1/me')
      .set('Authorization', `Bearer ${loginResponse.body.accessToken}`)
      .expect(200)
      .expect(({ body }) => {
        expect(body).toMatchObject({
          id: account.id,
          email: firstEmail,
          identityStatus: 'UNVERIFIED',
        });
      });
    await request(httpApp.getHttpServer())
      .get('/api/v1/me')
      .set('Authorization', `Bearer ${loginResponse.body.refreshToken}`)
      .expect(401);

    const rotatedResponse = await request(httpApp.getHttpServer())
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: loginResponse.body.refreshToken })
      .expect(200);
    expect(rotatedResponse.body.refreshToken).not.toBe(
      loginResponse.body.refreshToken,
    );
    expect(rotatedResponse.body.refreshToken).toMatch(/^[A-Za-z0-9_-]{43}$/);
    const storedRefresh = await database.refreshToken.findFirstOrThrow({
      where: { userId: account.id },
    });
    expect(storedRefresh.tokenHash).not.toBe(rotatedResponse.body.refreshToken);

    await request(httpApp.getHttpServer())
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: loginResponse.body.refreshToken })
      .expect(401);
    await request(httpApp.getHttpServer())
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: rotatedResponse.body.refreshToken })
      .expect(401);

    await sendCode(secondEmail).expect(200);
    const secondCode = sentCode;
    expect(secondCode).toMatch(/^\d{6}$/);
    const wrongCode = secondCode === '000000' ? '000001' : '000000';

    for (let attempt = 0; attempt < 5; attempt++) {
      await request(httpApp.getHttpServer())
        .post('/api/v1/auth/otp/verify')
        .send({ email: secondEmail, code: wrongCode })
        .expect(401);
    }

    const exhaustedOtp = await database.emailOtp.findFirstOrThrow({
      where: { emailKey: emailKeys[1] },
      orderBy: { createdAt: 'desc' },
    });
    expect(exhaustedOtp.attempts).toBe(5);

    await request(httpApp.getHttpServer())
      .post('/api/v1/auth/otp/verify')
      .send({ email: secondEmail, code: secondCode })
      .expect(401);

    for (let index = 0; index < 8; index++) {
      const extraEmail = `safarbag-${randomUUID()}@example.com`;
      emails.push(extraEmail);
      emailKeys.push(
        createHmac('sha256', hashSecret)
          .update(`email:${extraEmail}`)
          .digest('hex'),
      );
      await sendCode(extraEmail).expect(200);
    }

    await sendCode(`safarbag-${randomUUID()}@example.com`).expect(429);
  });
});
