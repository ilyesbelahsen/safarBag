import 'dotenv/config';
import { ValidationPipe } from '@nestjs/common';
import { Test, TestingModule } from '@nestjs/testing';
import { createHmac, randomBytes, randomUUID } from 'node:crypto';
import request from 'supertest';
import type { App } from 'supertest/types.js';
import { AppModule } from '../src/app.module.js';
import { OtpEmailService } from '../src/auth/otp-email.service.js';
import { PrismaService } from '../src/prisma/prisma.service.js';

describe('Password authentication (PostgreSQL)', () => {
  let app: import('@nestjs/common').INestApplication<App> | undefined;
  let prisma: PrismaService | undefined;
  let sentCode: string | undefined;
  let sentEmail: string | undefined;
  const emails: string[] = [];
  const userIds: string[] = [];
  const emailKeys: string[] = [];
  let ipKey: string | undefined;
  const hashSecret = process.env.AUTH_HASH_SECRET;
  const forwardedIp = `2001:db8::${randomBytes(8).toString('hex')}`;
  const delivery = {
    sendVerificationCode: vi.fn(
      async (email: string, code: string): Promise<void> => {
        sentEmail = email;
        sentCode = code;
      },
    ),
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
        await transaction.emailVerificationChallenge.deleteMany({
          where: { emailKey: { in: emailKeys } },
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
        await transaction.authLoginAttempt.deleteMany({
          where: {
            OR: [
              { emailKey: { in: emailKeys } },
              ...(ipKey ? [{ ipKey }] : []),
            ],
          },
        });
        await transaction.user.deleteMany({ where: { email: { in: emails } } });
      });
      await app?.close();
    }
  });

  it('registers verified users, logs in, rotates tokens and resets passwords', async () => {
    const httpApp = app;
    const database = prisma;
    if (!httpApp || !database) {
      throw new Error(
        'The authentication integration test app was not initialized.',
      );
    }

    const email = `safarbag-${randomUUID()}@example.com`;
    emails.push(email);
    const emailKey = createHmac('sha256', hashSecret!)
      .update(`email:${email}`)
      .digest('hex');
    emailKeys.push(emailKey);

    const requestCode = (path: string) =>
      request(httpApp.getHttpServer())
        .post(path)
        .set('X-Forwarded-For', forwardedIp)
        .send({ email });

    const registrationCodeResponse = await requestCode(
      '/api/v1/auth/register/email-code/request',
    )
      .expect(200)
      .expect({
        message:
          'If the address can receive e-mail, a verification code has been sent.',
      });
    expect(registrationCodeResponse.body).not.toHaveProperty('code');
    expect(sentEmail).toBe(email);
    const registrationCode = sentCode;
    expect(registrationCode).toMatch(/^\d{6}$/);

    const verification = await request(httpApp.getHttpServer())
      .post('/api/v1/auth/register/email-code/verify')
      .send({ email, code: registrationCode })
      .expect(200);
    expect(verification.body.verificationToken).toMatch(/^[A-Za-z0-9_-]{43}$/);

    const birthDate = new Date();
    birthDate.setUTCFullYear(birthDate.getUTCFullYear() - 25);
    const registrationPayload = {
      email,
      verificationToken: verification.body.verificationToken,
      firstName: 'Test',
      lastName: 'User',
      birthDate: birthDate.toISOString().slice(0, 10),
      salutation: 'PREFER_NOT_TO_SAY',
      password: 'correct-horse-battery',
      phone: '+33612345678',
    };
    await request(httpApp.getHttpServer())
      .post('/api/v1/auth/register')
      .send({ ...registrationPayload, birthDate: '2015-01-01' })
      .expect(400);
    await request(httpApp.getHttpServer())
      .post('/api/v1/auth/register')
      .send({ ...registrationPayload, password: 'short' })
      .expect(400);
    const registration = await request(httpApp.getHttpServer())
      .post('/api/v1/auth/register')
      .send(registrationPayload)
      .expect(201);
    expect(registration.body).toMatchObject({
      tokenType: 'Bearer',
      expiresIn: 900,
      user: { email },
    });

    const account = await database.user.findUniqueOrThrow({ where: { email } });
    userIds.push(account.id);
    expect(account.passwordHash).not.toBe('correct-horse-battery');
    expect(account.passwordHash).toMatch(/^\$argon2id\$/);
    expect(account.emailVerifiedAt).not.toBeNull();
    expect(account.phone).toBe('+33612345678');
    expect(account.identityStatus).toBe('UNVERIFIED');
    const storedRegistrationCode = await database.emailOtp.findFirstOrThrow({
      where: { emailKey },
      orderBy: { createdAt: 'desc' },
    });
    expect(storedRegistrationCode.purpose).toBe('REGISTRATION');
    expect(storedRegistrationCode.codeHash).not.toBe(registrationCode);
    expect(storedRegistrationCode.consumedAt).not.toBeNull();

    await request(httpApp.getHttpServer())
      .get('/api/v1/me')
      .set('Authorization', `Bearer ${registration.body.accessToken}`)
      .expect(200)
      .expect(({ body }) => {
        expect(body).toMatchObject({
          id: account.id,
          email,
          emailVerified: true,
          phoneVerified: false,
          identityStatus: 'UNVERIFIED',
        });
      });

    await request(httpApp.getHttpServer())
      .post('/api/v1/auth/password/login')
      .send({ email, password: 'incorrect-password' })
      .expect(401);
    const login = await request(httpApp.getHttpServer())
      .post('/api/v1/auth/password/login')
      .send({ email, password: 'correct-horse-battery' })
      .expect(200);

    const rotated = await request(httpApp.getHttpServer())
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: login.body.refreshToken })
      .expect(200);
    expect(rotated.body.refreshToken).not.toBe(login.body.refreshToken);

    await database.otpSendEvent.updateMany({
      where: { emailKey },
      data: { createdAt: new Date(Date.now() - 61_000) },
    });
    const knownResetResponse = await requestCode(
      '/api/v1/auth/password/reset/request',
    ).expect(200);
    const resetCode = sentCode;
    expect(resetCode).toMatch(/^\d{6}$/);
    const unknownEmail = `unknown-${randomUUID()}@example.com`;
    emails.push(unknownEmail);
    emailKeys.push(
      createHmac('sha256', hashSecret!)
        .update(`email:${unknownEmail}`)
        .digest('hex'),
    );
    const unknownResetResponse = await request(httpApp.getHttpServer())
      .post('/api/v1/auth/password/reset/request')
      .send({ email: unknownEmail })
      .expect(200);
    expect(knownResetResponse.body).toEqual(unknownResetResponse.body);
    await request(httpApp.getHttpServer())
      .post('/api/v1/auth/password/reset')
      .send({ email, code: resetCode, password: 'new-correct-password' })
      .expect(200);
    await request(httpApp.getHttpServer())
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: rotated.body.refreshToken })
      .expect(401);
    await request(httpApp.getHttpServer())
      .post('/api/v1/auth/password/login')
      .send({ email, password: 'correct-horse-battery' })
      .expect(401);
    await request(httpApp.getHttpServer())
      .post('/api/v1/auth/password/login')
      .send({ email, password: 'new-correct-password' })
      .expect(200);

    const bruteForceEmail = `unknown-${randomUUID()}@example.com`;
    emailKeys.push(
      createHmac('sha256', hashSecret!)
        .update(`email:${bruteForceEmail}`)
        .digest('hex'),
    );
    for (let attempt = 0; attempt < 10; attempt++) {
      await request(httpApp.getHttpServer())
        .post('/api/v1/auth/password/login')
        .send({ email: bruteForceEmail, password: 'incorrect-password' })
        .expect(401);
    }
    await request(httpApp.getHttpServer())
      .post('/api/v1/auth/password/login')
      .send({ email: bruteForceEmail, password: 'incorrect-password' })
      .expect(429);
  });

  it('limits e-mail verification codes to five attempts', async () => {
    const httpApp = app;
    const database = prisma;
    if (!httpApp || !database) {
      throw new Error(
        'The authentication integration test app was not initialized.',
      );
    }

    const email = `safarbag-${randomUUID()}@example.com`;
    emails.push(email);
    const emailKey = createHmac('sha256', hashSecret!)
      .update(`email:${email}`)
      .digest('hex');
    emailKeys.push(emailKey);
    const requestCode = request(httpApp.getHttpServer())
      .post('/api/v1/auth/register/email-code/request')
      .set('X-Forwarded-For', forwardedIp)
      .send({ email });

    await requestCode.expect(200);
    await request(httpApp.getHttpServer())
      .post('/api/v1/auth/register/email-code/request')
      .set('X-Forwarded-For', forwardedIp)
      .send({ email })
      .expect(429);
    const code = sentCode;
    expect(code).toMatch(/^\d{6}$/);
    const wrongCode = code === '000000' ? '000001' : '000000';
    for (let attempt = 0; attempt < 5; attempt++) {
      await request(httpApp.getHttpServer())
        .post('/api/v1/auth/register/email-code/verify')
        .send({ email, code: wrongCode })
        .expect(401);
    }
    const otp = await database.emailOtp.findFirstOrThrow({
      where: { emailKey },
      orderBy: { createdAt: 'desc' },
    });
    expect(otp.attempts).toBe(5);
    await request(httpApp.getHttpServer())
      .post('/api/v1/auth/register/email-code/verify')
      .send({ email, code })
      .expect(401);

    const legacyEmail = `legacy-${randomUUID()}@example.com`;
    emails.push(legacyEmail);
    const legacyEmailKey = createHmac('sha256', hashSecret!)
      .update(`email:${legacyEmail}`)
      .digest('hex');
    emailKeys.push(legacyEmailKey);
    const legacyUser = await database.user.create({
      data: { email: legacyEmail, emailVerifiedAt: null },
      select: { id: true },
    });
    userIds.push(legacyUser.id);
    await request(httpApp.getHttpServer())
      .post('/api/v1/auth/password/reset/request')
      .set('X-Forwarded-For', forwardedIp)
      .send({ email: legacyEmail })
      .expect(200);
    const legacyResetCode = sentCode;
    expect(legacyResetCode).toMatch(/^\d{6}$/);
    await request(httpApp.getHttpServer())
      .post('/api/v1/auth/password/reset')
      .send({
        email: legacyEmail,
        code: legacyResetCode,
        password: 'legacy-account-password',
      })
      .expect(200);
    await request(httpApp.getHttpServer())
      .post('/api/v1/auth/password/reset')
      .send({
        email: legacyEmail,
        code: legacyResetCode,
        password: 'another-password',
      })
      .expect(401);
    const updatedLegacyUser = await database.user.findUniqueOrThrow({
      where: { id: legacyUser.id },
    });
    expect(updatedLegacyUser.passwordHash).toMatch(/^\$argon2id\$/);
    expect(updatedLegacyUser.emailVerifiedAt).not.toBeNull();
    await request(httpApp.getHttpServer())
      .post('/api/v1/auth/password/login')
      .send({ email: legacyEmail, password: 'legacy-account-password' })
      .expect(200);
  });
});
