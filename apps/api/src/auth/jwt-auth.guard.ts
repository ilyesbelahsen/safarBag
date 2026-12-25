import {
  CanActivate,
  ExecutionContext,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import type { Request } from 'express';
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

    request.user = { id: payload.sub, email: payload.email };
    return true;
  }
}
