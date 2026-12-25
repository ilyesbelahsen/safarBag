import {
  Controller,
  Get,
  Req,
  UnauthorizedException,
  UseGuards,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service.js';
import type { AuthenticatedRequest } from './authenticated-request.js';
import { JwtAuthGuard } from './jwt-auth.guard.js';

@Controller()
export class MeController {
  constructor(private readonly prisma: PrismaService) {}

  @Get('me')
  @UseGuards(JwtAuthGuard)
  async getMe(@Req() request: AuthenticatedRequest) {
    const user = await this.prisma.user.findUnique({
      where: { id: request.user.id },
      select: {
        id: true,
        email: true,
        identityStatus: true,
        createdAt: true,
      },
    });

    if (!user || !user.email) {
      throw new UnauthorizedException(
        'The authenticated account is unavailable.',
      );
    }

    return user;
  }
}
