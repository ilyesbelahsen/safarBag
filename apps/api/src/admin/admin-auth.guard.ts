import {
  CanActivate,
  ExecutionContext,
  ForbiddenException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import type { Request } from 'express';
import { createHash } from 'node:crypto';
import { PrismaService } from '../prisma/prisma.service.js';

export type AdminRequest = Request & {
  admin: { id: string; email: string };
  adminSessionId: string;
};

@Injectable()
export class AdminSessionGuard implements CanActivate {
  constructor(private readonly prisma: PrismaService) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest<AdminRequest>();
    const token = request.headers.authorization?.match(/^Bearer ([^\s]+)$/i)?.[1];
    if (!token) {
      throw new UnauthorizedException('An administrator session is required.');
    }

    const tokenHash = createHash('sha256').update(token).digest('hex');
    const session = await this.prisma.adminSession.findUnique({
      where: { tokenHash },
      select: {
        id: true,
        expiresAt: true,
        revokedAt: true,
        user: {
          select: {
            id: true,
            email: true,
            role: true,
            deletedAt: true,
            suspendedAt: true,
          },
        },
      },
    });
    if (
      !session ||
      session.revokedAt ||
      session.expiresAt <= new Date()
    ) {
      throw new UnauthorizedException('The administrator session is invalid.');
    }
    if (
      session.user.role !== 'ADMIN' ||
      session.user.deletedAt ||
      session.user.suspendedAt
    ) {
      throw new ForbiddenException('Administrator access is unavailable.');
    }
    if (!session.user.email) {
      throw new UnauthorizedException('The administrator account is invalid.');
    }

    request.admin = {
      id: session.user.id,
      email: session.user.email,
    };
    request.adminSessionId = session.id;
    return true;
  }
}
