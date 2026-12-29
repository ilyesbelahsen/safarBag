import {
  ExecutionContext,
  ForbiddenException,
  UnauthorizedException,
} from '@nestjs/common';
import { createHash } from 'node:crypto';
import { PrismaService } from '../prisma/prisma.service.js';
import { AdminSessionGuard } from './admin-auth.guard.js';

describe('AdminSessionGuard', () => {
  const session = {
    id: 'session-id',
    expiresAt: new Date(Date.now() + 60_000),
    revokedAt: null,
    user: {
      id: 'admin-id',
      email: 'admin@example.com',
      role: 'ADMIN',
      deletedAt: null,
      suspendedAt: null,
    },
  };

  function setup(authorization: string | undefined, result = session) {
    const request = {
      headers: { authorization },
    };
    const findUnique = vi.fn().mockResolvedValue(result);
    const prisma = {
      adminSession: { findUnique },
    } as unknown as PrismaService;
    const context = {
      switchToHttp: () => ({ getRequest: () => request }),
    } as unknown as ExecutionContext;
    return {
      guard: new AdminSessionGuard(prisma),
      context,
      request,
      findUnique,
    };
  }

  it('rejects requests without an administrator session token', async () => {
    const { guard, context, findUnique } = setup(undefined);

    await expect(guard.canActivate(context)).rejects.toBeInstanceOf(
      UnauthorizedException,
    );
    expect(findUnique).not.toHaveBeenCalled();
  });

  it('checks the current database role on every request', async () => {
    const nonAdmin = {
      ...session,
      user: { ...session.user, role: 'USER' },
    };
    const { guard, context } = setup('Bearer opaque-token', nonAdmin);

    await expect(guard.canActivate(context)).rejects.toBeInstanceOf(
      ForbiddenException,
    );
  });

  it('rejects suspended administrators and revoked or expired sessions', async () => {
    const suspended = {
      ...session,
      user: { ...session.user, suspendedAt: new Date() },
    };
    const suspendedSetup = setup('Bearer opaque-token', suspended);
    await expect(
      suspendedSetup.guard.canActivate(suspendedSetup.context),
    ).rejects.toBeInstanceOf(ForbiddenException);

    const revokedSetup = setup('Bearer opaque-token', {
      ...session,
      revokedAt: new Date(),
    });
    await expect(
      revokedSetup.guard.canActivate(revokedSetup.context),
    ).rejects.toBeInstanceOf(UnauthorizedException);

    const expiredSetup = setup('Bearer opaque-token', {
      ...session,
      expiresAt: new Date(Date.now() - 1),
    });
    await expect(
      expiredSetup.guard.canActivate(expiredSetup.context),
    ).rejects.toBeInstanceOf(UnauthorizedException);
  });

  it('hashes the token, then attaches the verified admin and session to the request', async () => {
    const token = 'opaque-token';
    const { guard, context, request, findUnique } = setup(
      `Bearer ${token}`,
    );

    await expect(guard.canActivate(context)).resolves.toBe(true);
    expect(findUnique).toHaveBeenCalledWith({
      where: {
        tokenHash: createHash('sha256').update(token).digest('hex'),
      },
      select: expect.objectContaining({ user: expect.any(Object) }),
    });
    expect(request).toMatchObject({
      admin: { id: 'admin-id', email: 'admin@example.com' },
      adminSessionId: 'session-id',
    });
  });
});
