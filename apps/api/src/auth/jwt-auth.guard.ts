import {
  CanActivate,
  ExecutionContext,
  ForbiddenException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import type { Request } from 'express';
import { PrismaService } from '../prisma/prisma.service.js';
import type { AuthenticatedUser } from './authenticated-request.js';

type RequestWithUser = Request & { user?: AuthenticatedUser };

type AccessTokenPayload = {
  sub?: unknown;
  email?: unknown;
  tokenUse?: unknown;
};

const JWT_ISSUER = 'safarbag-api';
const JWT_AUDIENCE = 'safarbag-clients';

@Injectable()
export class JwtAuthGuard implements CanActivate {
  constructor(
    private readonly jwt: JwtService,
    private readonly config: ConfigService,
    private readonly prisma: PrismaService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest<RequestWithUser>();
    const authorization = request.headers.authorization;
    const match = authorization?.match(/^Bearer ([^\s]+)$/i);

    if (!match) {
      throw new UnauthorizedException(
        'A valid bearer access token is required.',
      );
    }

    let payload: AccessTokenPayload;
    try {
      payload = await this.jwt.verifyAsync<AccessTokenPayload>(match[1], {
        secret: this.config.getOrThrow<string>('JWT_ACCESS_SECRET'),
        issuer: JWT_ISSUER,
        audience: JWT_AUDIENCE,
        algorithms: ['HS256'],
      });
    } catch {
      throw new UnauthorizedException(
        'The access token is invalid or expired.',
      );
    }

    if (
      !payload ||
      typeof payload.sub !== 'string' ||
      typeof payload.email !== 'string' ||
      payload.tokenUse !== 'access'
    ) {
      throw new UnauthorizedException(
        'The access token is invalid or expired.',
      );
    }

    const user = await this.prisma.user.findFirst({
      where: {
        id: payload.sub,
        email: payload.email,
        deletedAt: null,
      },
      select: { id: true, email: true, suspendedAt: true },
    });
    if (!user?.email) {
      throw new UnauthorizedException(
        'The authenticated account is unavailable.',
      );
    }
    if (user.suspendedAt) {
      throw new ForbiddenException('This account is suspended.');
    }

    request.user = { id: user.id, email: user.email };
    return true;
  }
}
