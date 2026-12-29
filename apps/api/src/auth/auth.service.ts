import {
  BadRequestException,
  ForbiddenException,
  HttpException,
  HttpStatus,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { EmailOtpPurpose, Prisma, UserRole } from '@prisma/client';
import argon2 from 'argon2';
import {
  createHash,
  createHmac,
  randomBytes,
  randomInt,
  randomUUID,
  timingSafeEqual,
} from 'node:crypto';
import { PrismaService } from '../prisma/prisma.service.js';
import { OtpEmailService } from './otp-email.service.js';
import { RegisterDto } from './dto/register.dto.js';
import { ResetPasswordDto } from './dto/reset-password.dto.js';

const OTP_TTL_MS = 10 * 60 * 1_000;
const OTP_MAX_ATTEMPTS = 5;
const OTP_SEND_COOLDOWN_MS = 60 * 1_000;
const OTP_EMAIL_HOURLY_LIMIT = 5;
const OTP_IP_HOURLY_LIMIT = 10;
const RATE_WINDOW_MS = 60 * 60 * 1_000;
const RATE_EVENT_RETENTION_MS = 24 * RATE_WINDOW_MS;
const OTP_RETENTION_AFTER_EXPIRY_MS = 24 * RATE_WINDOW_MS;
const LOGIN_WINDOW_MS = 15 * 60 * 1_000;
const LOGIN_EMAIL_LIMIT = 10;
const LOGIN_IP_LIMIT = 30;
const ACCESS_TOKEN_TTL_SECONDS = 15 * 60;
const REFRESH_TOKEN_TTL_MS = 30 * 24 * 60 * 60 * 1_000;
const AUTH_TRANSACTION_OPTIONS = { maxWait: 10_000, timeout: 10_000 };

type AuthResponse = {
  accessToken: string;
  refreshToken: string;
  tokenType: 'Bearer';
  expiresIn: number;
  user: {
    id: string;
    email: string;
  };
};

type OtpVerificationResult =
  | { status: 'invalid' }
  | {
      status: 'valid';
      userId: string;
      email: string;
      refreshToken: string;
    };

type RefreshResult =
  | { status: 'invalid' }
  | { status: 'reused' }
  | {
      status: 'valid';
      userId: string;
      email: string;
      refreshToken: string;
    };

@Injectable()
export class AuthService {
  private readonly hashSecret: string;
  private dummyPasswordHash?: Promise<string>;

  constructor(
    private readonly prisma: PrismaService,
    private readonly jwt: JwtService,
    private readonly emailService: OtpEmailService,
    config: ConfigService,
  ) {
    this.hashSecret = config.getOrThrow<string>('AUTH_HASH_SECRET');
  }

  async requestRegistrationCode(
    emailInput: string,
    clientIp: string,
  ): Promise<{ message: string }> {
    await this.requestEmailCode(
      emailInput,
      clientIp,
      EmailOtpPurpose.REGISTRATION,
    );
    return {
      message:
        'If the address can receive e-mail, a verification code has been sent.',
    };
  }

  async requestPasswordReset(
    emailInput: string,
    clientIp: string,
  ): Promise<{ message: string }> {
    await this.requestEmailCode(
      emailInput,
      clientIp,
      EmailOtpPurpose.PASSWORD_RESET,
    );
    return {
      message:
        'If the address can receive e-mail, a verification code has been sent.',
    };
  }

  private async requestEmailCode(
    emailInput: string,
    clientIp: string,
    purpose: EmailOtpPurpose,
  ): Promise<void> {
    const email = emailInput.trim().toLowerCase();
    const emailKey = this.hashValue(`email:${email}`);
    const ipKey = this.hashValue(`ip:${clientIp}`);
    const code = randomInt(0, 1_000_000).toString().padStart(6, '0');
    const now = new Date();

    await this.prisma.$transaction(async (transaction) => {
      await transaction.$queryRaw`
        SELECT pg_advisory_xact_lock(hashtextextended(${`email:${emailKey}`}, 0))
          IS NULL AS locked
      `;
      await transaction.$queryRaw`
        SELECT pg_advisory_xact_lock(hashtextextended(${`ip:${ipKey}`}, 0))
          IS NULL AS locked
      `;

      const windowStart = new Date(now.getTime() - RATE_WINDOW_MS);
      const [emailSends, ipSends, previousSend] = await Promise.all([
        transaction.otpSendEvent.count({
          where: { emailKey, createdAt: { gte: windowStart } },
        }),
        transaction.otpSendEvent.count({
          where: { ipKey, createdAt: { gte: windowStart } },
        }),
        transaction.otpSendEvent.findFirst({
          where: { emailKey },
          orderBy: { createdAt: 'desc' },
          select: { createdAt: true },
        }),
      ]);

      if (
        emailSends >= OTP_EMAIL_HOURLY_LIMIT ||
        ipSends >= OTP_IP_HOURLY_LIMIT ||
        (previousSend &&
          now.getTime() - previousSend.createdAt.getTime() <
            OTP_SEND_COOLDOWN_MS)
      ) {
        throw new HttpException(
          'Too many login-code requests. Please try again later.',
          HttpStatus.TOO_MANY_REQUESTS,
        );
      }

      await transaction.otpSendEvent.deleteMany({
        where: {
          createdAt: { lt: new Date(now.getTime() - RATE_EVENT_RETENTION_MS) },
        },
      });
      await transaction.emailOtp.deleteMany({
        where: {
          expiresAt: {
            lt: new Date(now.getTime() - OTP_RETENTION_AFTER_EXPIRY_MS),
          },
        },
      });
      await transaction.emailVerificationChallenge.deleteMany({
        where: {
          expiresAt: {
            lt: new Date(now.getTime() - OTP_RETENTION_AFTER_EXPIRY_MS),
          },
        },
      });
      await transaction.emailOtp.updateMany({
        where: { emailKey, consumedAt: null },
        data: { consumedAt: now },
      });
      await transaction.emailOtp.create({
        data: {
          emailKey,
          codeHash: this.hashOtp(emailKey, code),
          purpose,
          expiresAt: new Date(now.getTime() + OTP_TTL_MS),
        },
      });
      await transaction.otpSendEvent.create({ data: { emailKey, ipKey } });
    }, AUTH_TRANSACTION_OPTIONS);

    await this.emailService.sendVerificationCode(email, code, purpose);
  }

  async verifyRegistrationCode(
    emailInput: string,
    code: string,
  ): Promise<{ verificationToken: string; expiresIn: number }> {
    const email = emailInput.trim().toLowerCase();
    const emailKey = this.hashValue(`email:${email}`);
    const now = new Date();

    const verificationToken = randomBytes(32).toString('base64url');
    const valid = await this.prisma.$transaction(async (transaction) => {
      const otp = await this.findOtp(
        transaction,
        emailKey,
        EmailOtpPurpose.REGISTRATION,
        now,
      );
      if (!otp || !this.matchesOtp(emailKey, code, otp.codeHash)) {
        if (otp) await this.incrementOtpAttempt(transaction, otp.id, now);
        return false;
      }
      const consumed = await this.consumeOtp(transaction, otp.id, now);
      if (!consumed) return false;

      await transaction.emailVerificationChallenge.updateMany({
        where: { emailKey, consumedAt: null },
        data: { consumedAt: now },
      });
      await transaction.emailVerificationChallenge.create({
        data: {
          emailKey,
          tokenHash: this.hashChallenge(verificationToken),
          expiresAt: new Date(now.getTime() + OTP_TTL_MS),
        },
      });
      return true;
    }, AUTH_TRANSACTION_OPTIONS);

    if (!valid) {
      throw new UnauthorizedException('The login code is invalid or expired.');
    }
    return { verificationToken, expiresIn: OTP_TTL_MS / 1_000 };
  }

  async register(input: RegisterDto): Promise<AuthResponse> {
    const birthDate = new Date(`${input.birthDate}T00:00:00.000Z`);
    if (!this.isAtLeast18(birthDate)) {
      throw new BadRequestException('You must be at least 18 years old.');
    }
    const email = input.email.trim().toLowerCase();
    const emailKey = this.hashValue(`email:${email}`);
    const verificationHash = this.hashChallenge(input.verificationToken);
    const now = new Date();
    const verifiedChallenge =
      await this.prisma.emailVerificationChallenge.findUnique({
        where: { tokenHash: verificationHash },
      });
    if (
      !verifiedChallenge ||
      verifiedChallenge.emailKey !== emailKey ||
      verifiedChallenge.consumedAt ||
      verifiedChallenge.expiresAt <= now
    ) {
      throw new UnauthorizedException(
        'Unable to complete registration. Verify the details and try again.',
      );
    }
    const passwordHash = await this.hashPassword(input.password);
    const fullName = `${input.firstName.trim()} ${input.lastName.trim()}`;

    let result: OtpVerificationResult;
    try {
      result = await this.prisma.$transaction(
        async (transaction): Promise<OtpVerificationResult> => {
          const challengeLock = await transaction.$queryRaw<
            Array<{ id: string }>
          >`
          SELECT id FROM email_verification_challenges
          WHERE token_hash = ${verificationHash}
          FOR UPDATE
        `;
          if (challengeLock.length !== 1) return { status: 'invalid' };

          const challenge =
            await transaction.emailVerificationChallenge.findUnique({
              where: { tokenHash: verificationHash },
            });
          if (
            !challenge ||
            challenge.emailKey !== emailKey ||
            challenge.consumedAt ||
            challenge.expiresAt <= now
          ) {
            return { status: 'invalid' };
          }
          const consumed =
            await transaction.emailVerificationChallenge.updateMany({
              where: {
                id: challenge.id,
                consumedAt: null,
                expiresAt: { gt: now },
              },
              data: { consumedAt: now },
            });
          if (consumed.count !== 1) return { status: 'invalid' };

          const existing = await transaction.user.findUnique({
            where: { email },
            select: { id: true, passwordHash: true, deletedAt: true },
          });
          if (existing?.passwordHash || existing?.deletedAt) {
            throw new UnauthorizedException(
              'Unable to complete registration. Verify the details and try again.',
            );
          }
          const user = existing
            ? await transaction.user.update({
                where: { id: existing.id },
                data: {
                  name: fullName,
                  firstName: input.firstName.trim(),
                  lastName: input.lastName.trim(),
                  birthDate,
                  salutation: input.salutation,
                  phone: input.phone,
                  passwordHash,
                  emailVerifiedAt: now,
                },
                select: { id: true },
              })
            : await transaction.user.create({
                data: {
                  email,
                  name: fullName,
                  firstName: input.firstName.trim(),
                  lastName: input.lastName.trim(),
                  birthDate,
                  salutation: input.salutation,
                  phone: input.phone,
                  passwordHash,
                  emailVerifiedAt: now,
                },
                select: { id: true },
              });
          const refreshToken = await this.createRefreshToken(
            transaction,
            user.id,
            randomUUID(),
            now,
          );
          return { status: 'valid', userId: user.id, email, refreshToken };
        },
        AUTH_TRANSACTION_OPTIONS,
      );
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2002'
      ) {
        throw new UnauthorizedException(
          'Unable to complete registration. Verify the details and try again.',
        );
      }
      throw error;
    }

    if (result.status !== 'valid') {
      throw new UnauthorizedException('Unable to verify this registration.');
    }
    return this.createAuthResponse(
      result.userId,
      result.email,
      result.refreshToken,
    );
  }

  async loginWithPassword(
    emailInput: string,
    password: string,
    clientIp: string,
  ): Promise<AuthResponse> {
    const user = await this.verifyPasswordCredentials(
      emailInput,
      password,
      clientIp,
    );
    const now = new Date();

    const result = await this.prisma.$transaction(async (transaction) => {
      const lockedUser = await transaction.$queryRaw<Array<{ id: string }>>`
        SELECT id FROM users
        WHERE id = ${user.id}::uuid AND email = ${user.email}
          AND password_hash = ${user.passwordHash}
          AND deleted_at IS NULL AND suspended_at IS NULL
        FOR SHARE
      `;
      if (lockedUser.length !== 1) return null;
      const refreshToken = await this.createRefreshToken(
        transaction,
        user.id,
        randomUUID(),
        now,
      );
      return refreshToken;
    }, AUTH_TRANSACTION_OPTIONS);
    if (!result) {
      throw new UnauthorizedException('The e-mail or password is invalid.');
    }
    return this.createAuthResponse(user.id, user.email, result);
  }

  async verifyAdminPasswordCredentials(
    emailInput: string,
    password: string,
    clientIp: string,
  ): Promise<{ id: string; email: string }> {
    const user = await this.verifyPasswordCredentials(
      emailInput,
      password,
      clientIp,
    );
    if (user.role !== UserRole.ADMIN) {
      throw new ForbiddenException('Administrator access is required.');
    }
    return { id: user.id, email: user.email };
  }

  private async verifyPasswordCredentials(
    emailInput: string,
    password: string,
    clientIp: string,
  ): Promise<{
    id: string;
    email: string;
    passwordHash: string;
    role: UserRole;
  }> {
    const email = emailInput.trim().toLowerCase();
    const emailKey = this.hashValue(`email:${email}`);
    const ipKey = this.hashValue(`ip:${clientIp}`);
    const now = new Date();
    await this.reserveLoginAttempt(emailKey, ipKey, now);

    const user = await this.prisma.user.findFirst({
      where: { email, deletedAt: null },
      select: {
        id: true,
        email: true,
        passwordHash: true,
        role: true,
        suspendedAt: true,
      },
    });
    const passwordHash =
      user?.passwordHash ?? (await this.getDummyPasswordHash());
    const passwordMatches = await argon2.verify(passwordHash, password);
    if (
      !user?.email ||
      !user.passwordHash ||
      !passwordMatches ||
      user.suspendedAt
    ) {
      throw new UnauthorizedException('The e-mail or password is invalid.');
    }
    return {
      id: user.id,
      email: user.email,
      passwordHash: user.passwordHash,
      role: user.role,
    };
  }

  async resetPassword(input: ResetPasswordDto): Promise<{ message: string }> {
    const email = input.email.trim().toLowerCase();
    const emailKey = this.hashValue(`email:${email}`);
    const now = new Date();
    const result = await this.prisma.$transaction(async (transaction) => {
      const otp = await this.findOtp(
        transaction,
        emailKey,
        EmailOtpPurpose.PASSWORD_RESET,
        now,
      );
      if (!otp || !this.matchesOtp(emailKey, input.code, otp.codeHash)) {
        if (otp) await this.incrementOtpAttempt(transaction, otp.id, now);
        return false;
      }

      await transaction.$queryRaw`
        SELECT pg_advisory_xact_lock(hashtextextended(${`email:${emailKey}`}, 0))
          IS NULL AS locked
      `;
      const activeUser = await transaction.$queryRaw<Array<{ id: string }>>`
        SELECT id FROM users
        WHERE email = ${email} AND deleted_at IS NULL
        FOR UPDATE
      `;
      if (activeUser.length !== 1) {
        await this.consumeOtp(transaction, otp.id, now);
        return false;
      }

      const passwordHash = await this.hashPassword(input.password);
      const consumed = await this.consumeOtp(transaction, otp.id, now);
      if (!consumed) return false;
      await transaction.user.update({
        where: { id: activeUser[0].id },
        data: { passwordHash, emailVerifiedAt: now },
      });
      await transaction.refreshToken.deleteMany({
        where: { userId: activeUser[0].id },
      });
      return true;
    }, AUTH_TRANSACTION_OPTIONS);
    if (!result) {
      throw new UnauthorizedException('The code is invalid or expired.');
    }
    return { message: 'If the code is valid, the password has been updated.' };
  }

  private async reserveLoginAttempt(
    emailKey: string,
    ipKey: string,
    now: Date,
  ): Promise<void> {
    await this.prisma.$transaction(async (transaction) => {
      await transaction.$queryRaw`
        SELECT pg_advisory_xact_lock(hashtextextended(${`email:${emailKey}`}, 0))
          IS NULL AS locked
      `;
      await transaction.$queryRaw`
        SELECT pg_advisory_xact_lock(hashtextextended(${`ip:${ipKey}`}, 0))
          IS NULL AS locked
      `;
      const windowStart = new Date(now.getTime() - LOGIN_WINDOW_MS);
      const [emailAttempts, ipAttempts] = await Promise.all([
        transaction.authLoginAttempt.count({
          where: { emailKey, createdAt: { gte: windowStart } },
        }),
        transaction.authLoginAttempt.count({
          where: { ipKey, createdAt: { gte: windowStart } },
        }),
      ]);
      if (emailAttempts >= LOGIN_EMAIL_LIMIT || ipAttempts >= LOGIN_IP_LIMIT) {
        throw new HttpException(
          'Too many sign-in attempts. Please try again later.',
          HttpStatus.TOO_MANY_REQUESTS,
        );
      }
      await transaction.authLoginAttempt.deleteMany({
        where: {
          createdAt: {
            lt: new Date(now.getTime() - RATE_EVENT_RETENTION_MS),
          },
        },
      });
      await transaction.authLoginAttempt.create({
        data: { emailKey, ipKey },
      });
    }, AUTH_TRANSACTION_OPTIONS);
  }

  private async findOtp(
    transaction: Prisma.TransactionClient,
    emailKey: string,
    purpose: EmailOtpPurpose,
    now: Date,
  ) {
    return transaction.emailOtp.findFirst({
      where: {
        emailKey,
        purpose,
        consumedAt: null,
        expiresAt: { gt: now },
        attempts: { lt: OTP_MAX_ATTEMPTS },
      },
      orderBy: { createdAt: 'desc' },
    });
  }

  private matchesOtp(
    emailKey: string,
    code: string,
    codeHash: string,
  ): boolean {
    const expectedHash = Buffer.from(codeHash, 'hex');
    const actualHash = Buffer.from(this.hashOtp(emailKey, code), 'hex');
    return (
      expectedHash.length === actualHash.length &&
      timingSafeEqual(expectedHash, actualHash)
    );
  }

  private async incrementOtpAttempt(
    transaction: Prisma.TransactionClient,
    otpId: string,
    now: Date,
  ): Promise<void> {
    await transaction.emailOtp.updateMany({
      where: {
        id: otpId,
        consumedAt: null,
        expiresAt: { gt: now },
        attempts: { lt: OTP_MAX_ATTEMPTS },
      },
      data: { attempts: { increment: 1 } },
    });
  }

  private async consumeOtp(
    transaction: Prisma.TransactionClient,
    otpId: string,
    now: Date,
  ): Promise<boolean> {
    const consumed = await transaction.emailOtp.updateMany({
      where: {
        id: otpId,
        consumedAt: null,
        expiresAt: { gt: now },
        attempts: { lt: OTP_MAX_ATTEMPTS },
      },
      data: { consumedAt: now },
    });
    return consumed.count === 1;
  }

  private hashPassword(password: string): Promise<string> {
    return argon2.hash(password, {
      type: argon2.argon2id,
      memoryCost: 19_456,
      timeCost: 2,
      parallelism: 1,
      hashLength: 32,
    });
  }

  private getDummyPasswordHash(): Promise<string> {
    return (this.dummyPasswordHash ??= this.hashPassword(
      randomBytes(32).toString('base64url'),
    ));
  }

  private hashChallenge(token: string): string {
    return createHash('sha256').update(token).digest('hex');
  }

  private isAtLeast18(birthDate: Date): boolean {
    const now = new Date();
    let age = now.getUTCFullYear() - birthDate.getUTCFullYear();
    if (
      now.getUTCMonth() < birthDate.getUTCMonth() ||
      (now.getUTCMonth() === birthDate.getUTCMonth() &&
        now.getUTCDate() < birthDate.getUTCDate())
    ) {
      age--;
    }
    return age >= 18;
  }

  async refresh(refreshToken: string): Promise<AuthResponse> {
    const tokenHash = this.hashRefreshToken(refreshToken);
    const now = new Date();

    const result = await this.prisma.$transaction(
      async (transaction): Promise<RefreshResult> => {
        const current = await transaction.refreshToken.findUnique({
          where: { tokenHash },
          include: {
            user: {
              select: {
                id: true,
                email: true,
                deletedAt: true,
                suspendedAt: true,
              },
            },
          },
        });

        if (!current) {
          return { status: 'invalid' };
        }

        if (
          !current.user.email ||
          current.user.deletedAt ||
          current.user.suspendedAt
        ) {
          return { status: 'invalid' };
        }

        const activeUser = await transaction.$queryRaw<Array<{ id: string }>>`
          SELECT id FROM users
          WHERE id = ${current.user.id}::uuid
            AND email = ${current.user.email}
            AND deleted_at IS NULL AND suspended_at IS NULL
          FOR SHARE
        `;
        if (activeUser.length !== 1) {
          return { status: 'invalid' };
        }

        if (current.rotatedAt || current.revokedAt) {
          await this.revokeTokenFamily(transaction, current.familyId, now);
          return { status: 'reused' };
        }

        if (current.expiresAt <= now) {
          return { status: 'invalid' };
        }

        const consumed = await transaction.refreshToken.updateMany({
          where: {
            id: current.id,
            rotatedAt: null,
            revokedAt: null,
            expiresAt: { gt: now },
          },
          data: { rotatedAt: now },
        });

        if (consumed.count !== 1) {
          await this.revokeTokenFamily(transaction, current.familyId, now);
          return { status: 'reused' };
        }

        const nextRefreshToken = await this.createRefreshToken(
          transaction,
          current.user.id,
          current.familyId,
          now,
        );

        return {
          status: 'valid',
          userId: current.user.id,
          email: current.user.email,
          refreshToken: nextRefreshToken,
        };
      },
      AUTH_TRANSACTION_OPTIONS,
    );

    if (result.status !== 'valid') {
      throw new UnauthorizedException(
        result.status === 'reused'
          ? 'Refresh token reuse detected. Please sign in again.'
          : 'The refresh token is invalid or expired.',
      );
    }

    return this.createAuthResponse(
      result.userId,
      result.email,
      result.refreshToken,
    );
  }

  private async createRefreshToken(
    transaction: Prisma.TransactionClient,
    userId: string,
    familyId: string,
    now: Date,
  ): Promise<string> {
    const token = randomBytes(32).toString('base64url');
    await transaction.refreshToken.create({
      data: {
        userId,
        familyId,
        tokenHash: this.hashRefreshToken(token),
        expiresAt: new Date(now.getTime() + REFRESH_TOKEN_TTL_MS),
      },
    });
    return token;
  }

  private async revokeTokenFamily(
    transaction: Prisma.TransactionClient,
    familyId: string,
    now: Date,
  ): Promise<void> {
    await transaction.refreshToken.updateMany({
      where: { familyId, revokedAt: null },
      data: { revokedAt: now },
    });
  }

  private async createAuthResponse(
    userId: string,
    email: string,
    refreshToken: string,
  ): Promise<AuthResponse> {
    return {
      accessToken: await this.jwt.signAsync({
        sub: userId,
        email,
        tokenUse: 'access',
      }),
      refreshToken,
      tokenType: 'Bearer',
      expiresIn: ACCESS_TOKEN_TTL_SECONDS,
      user: { id: userId, email },
    };
  }

  private hashOtp(emailKey: string, code: string): string {
    return this.hashValue(`otp:${emailKey}:${code}`);
  }

  private hashRefreshToken(token: string): string {
    return createHash('sha256').update(token).digest('hex');
  }

  private hashValue(value: string): string {
    return createHmac('sha256', this.hashSecret).update(value).digest('hex');
  }
}
