import {
  HttpException,
  HttpStatus,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { Prisma } from '@prisma/client';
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

const OTP_TTL_MS = 10 * 60 * 1_000;
const OTP_MAX_ATTEMPTS = 5;
const OTP_SEND_COOLDOWN_MS = 60 * 1_000;
const OTP_EMAIL_HOURLY_LIMIT = 5;
const OTP_IP_HOURLY_LIMIT = 10;
const RATE_WINDOW_MS = 60 * 60 * 1_000;
const RATE_EVENT_RETENTION_MS = 24 * RATE_WINDOW_MS;
const OTP_RETENTION_AFTER_EXPIRY_MS = 24 * RATE_WINDOW_MS;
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

  constructor(
    private readonly prisma: PrismaService,
    private readonly jwt: JwtService,
    private readonly emailService: OtpEmailService,
    config: ConfigService,
  ) {
    this.hashSecret = config.getOrThrow<string>('AUTH_HASH_SECRET');
  }

  async requestOtp(
    emailInput: string,
    clientIp: string,
  ): Promise<{ message: string }> {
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
      await transaction.emailOtp.updateMany({
        where: { emailKey, consumedAt: null },
        data: { consumedAt: now },
      });
      await transaction.emailOtp.create({
        data: {
          emailKey,
          codeHash: this.hashOtp(emailKey, code),
          expiresAt: new Date(now.getTime() + OTP_TTL_MS),
        },
      });
      await transaction.otpSendEvent.create({ data: { emailKey, ipKey } });
    }, AUTH_TRANSACTION_OPTIONS);

    await this.emailService.sendLoginCode(email, code);
    return {
      message: 'If the address can receive e-mail, a login code has been sent.',
    };
  }

  async verifyOtp(emailInput: string, code: string): Promise<AuthResponse> {
    const email = emailInput.trim().toLowerCase();
    const emailKey = this.hashValue(`email:${email}`);
    const now = new Date();

    const result = await this.prisma.$transaction(
      async (transaction): Promise<OtpVerificationResult> => {
        const otp = await transaction.emailOtp.findFirst({
          where: {
            emailKey,
            consumedAt: null,
            expiresAt: { gt: now },
            attempts: { lt: OTP_MAX_ATTEMPTS },
          },
          orderBy: { createdAt: 'desc' },
        });

        if (!otp) {
          return { status: 'invalid' };
        }

        const expectedHash = Buffer.from(otp.codeHash, 'hex');
        const actualHash = Buffer.from(this.hashOtp(emailKey, code), 'hex');
        if (
          expectedHash.length !== actualHash.length ||
          !timingSafeEqual(expectedHash, actualHash)
        ) {
          await transaction.emailOtp.updateMany({
            where: {
              id: otp.id,
              consumedAt: null,
              expiresAt: { gt: now },
              attempts: { lt: OTP_MAX_ATTEMPTS },
            },
            data: { attempts: { increment: 1 } },
          });
          return { status: 'invalid' };
        }

        const consumed = await transaction.emailOtp.updateMany({
          where: {
            id: otp.id,
            codeHash: otp.codeHash,
            consumedAt: null,
            expiresAt: { gt: now },
            attempts: { lt: OTP_MAX_ATTEMPTS },
          },
          data: { consumedAt: now },
        });
        if (consumed.count !== 1) {
          return { status: 'invalid' };
        }

        const user = await transaction.user.upsert({
          where: { email },
          create: { email },
          update: {},
          select: { id: true },
        });
        const refreshToken = await this.createRefreshToken(
          transaction,
          user.id,
          randomUUID(),
          now,
        );

        return {
          status: 'valid',
          userId: user.id,
          email,
          refreshToken,
        };
      },
      AUTH_TRANSACTION_OPTIONS,
    );

    if (result.status !== 'valid') {
      throw new UnauthorizedException('The login code is invalid or expired.');
    }

    return this.createAuthResponse(
      result.userId,
      result.email,
      result.refreshToken,
    );
  }

  async refresh(refreshToken: string): Promise<AuthResponse> {
    const tokenHash = this.hashRefreshToken(refreshToken);
    const now = new Date();

    const result = await this.prisma.$transaction(
      async (transaction): Promise<RefreshResult> => {
        const current = await transaction.refreshToken.findUnique({
          where: { tokenHash },
          include: {
            user: { select: { id: true, email: true, deletedAt: true } },
          },
        });

        if (!current) {
          return { status: 'invalid' };
        }

        if (!current.user.email || current.user.deletedAt) {
          return { status: 'invalid' };
        }

        const activeUser = await transaction.$queryRaw<
          Array<{ id: string }>
        >`
          SELECT id FROM users
          WHERE id = ${current.user.id}::uuid
            AND email = ${current.user.email}
            AND deleted_at IS NULL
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
