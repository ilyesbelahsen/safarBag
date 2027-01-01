import {
  Body,
  BadRequestException,
  Controller,
  Delete,
  Get,
  Patch,
  Post,
  Req,
  Res,
  UploadedFile,
  UnauthorizedException,
  UseInterceptors,
  UseGuards,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import type { Response } from 'express';
import type { Buffer } from 'node:buffer';
import { PrismaService } from '../prisma/prisma.service.js';
import type { AuthenticatedRequest } from './authenticated-request.js';
import { JwtAuthGuard } from './jwt-auth.guard.js';
import { ProfileService } from './profile.service.js';
import { UpdateCommunicationPreferencesDto } from './dto/update-communication-preferences.dto.js';
import { UpdateProfileDto } from './dto/update-profile.dto.js';
import { RegisterPushDeviceDto } from '../notifications/dto/register-push-device.dto.js';
import { RemovePushDeviceDto } from '../notifications/dto/remove-push-device.dto.js';
import { UpdatePushPreferencesDto } from '../notifications/dto/update-push-preferences.dto.js';
import { PushNotificationsService } from '../notifications/push-notifications.service.js';

type UploadedProfilePhoto = {
  buffer: Buffer;
  size: number;
};

@Controller()
export class MeController {
  constructor(
    private readonly prisma: PrismaService,
    private readonly profile: ProfileService,
    private readonly pushNotifications: PushNotificationsService,
  ) {}

  @Get('me')
  @UseGuards(JwtAuthGuard)
  async getMe(@Req() request: AuthenticatedRequest) {
    const user = await this.prisma.user.findUnique({
      where: { id: request.user.id },
      select: {
        id: true,
        email: true,
        name: true,
        phone: true,
        postalAddress: true,
        description: true,
        photoContentType: true,
        emailProductUpdates: true,
        emailPromotions: true,
        pushMessages: true,
        pushBookingUpdates: true,
        deletedAt: true,
        identityStatus: true,
        identityReviewReason: true,
        emailVerifiedAt: true,
        phoneVerifiedAt: true,
        createdAt: true,
      },
    });

    if (!user || !user.email || user.deletedAt) {
      throw new UnauthorizedException(
        'The authenticated account is unavailable.',
      );
    }

    return {
      id: user.id,
      email: user.email,
      name: user.name,
      phone: user.phone,
      postalAddress: user.postalAddress,
      description: user.description,
      identityStatus: user.identityStatus,
      identityReviewReason: user.identityReviewReason,
      emailVerified: user.emailVerifiedAt !== null,
      phoneVerified: user.phoneVerifiedAt !== null,
      profilePhotoAvailable: user.photoContentType !== null,
      emailProductUpdates: user.emailProductUpdates,
      emailPromotions: user.emailPromotions,
      pushMessages: user.pushMessages,
      pushBookingUpdates: user.pushBookingUpdates,
      savingsAvailable: false,
      totalTrips: await this.prisma.trip.count({
        where: {
          travelerId: user.id,
          status: { in: ['PUBLISHED', 'COMPLETED'] },
        },
      }),
      createdAt: user.createdAt,
    };
  }

  @Patch('me')
  @UseGuards(JwtAuthGuard)
  async updateMe(
    @Req() request: AuthenticatedRequest,
    @Body() input: UpdateProfileDto,
  ) {
    return this.profile.updateProfile(request.user.id, input);
  }

  @Post('me/identity-verification')
  @UseGuards(JwtAuthGuard)
  requestIdentityVerification(@Req() request: AuthenticatedRequest) {
    return this.profile.requestIdentityVerification(request.user.id);
  }

  @Patch('me/communication-preferences')
  @UseGuards(JwtAuthGuard)
  async updateCommunicationPreferences(
    @Req() request: AuthenticatedRequest,
    @Body() input: UpdateCommunicationPreferencesDto,
  ) {
    return this.profile.updateCommunicationPreferences(request.user.id, input);
  }

  @Post('me/push-devices')
  @UseGuards(JwtAuthGuard)
  registerPushDevice(
    @Req() request: AuthenticatedRequest,
    @Body() input: RegisterPushDeviceDto,
  ) {
    return this.pushNotifications.registerDevice(request.user.id, input);
  }

  @Delete('me/push-devices')
  @UseGuards(JwtAuthGuard)
  removePushDevice(
    @Req() request: AuthenticatedRequest,
    @Body() input: RemovePushDeviceDto,
  ) {
    return this.pushNotifications.removeDevice(request.user.id, input.token);
  }

  @Patch('me/push-preferences')
  @UseGuards(JwtAuthGuard)
  updatePushPreferences(
    @Req() request: AuthenticatedRequest,
    @Body() input: UpdatePushPreferencesDto,
  ) {
    return this.pushNotifications.updatePreferences(request.user.id, input);
  }

  @Get('me/photo')
  @UseGuards(JwtAuthGuard)
  async getProfilePhoto(
    @Req() request: AuthenticatedRequest,
    @Res() response: Response,
  ): Promise<void> {
    const photo = await this.profile.getPhoto(request.user.id);
    response
      .setHeader('Content-Type', photo.contentType)
      .setHeader('Cache-Control', 'private, no-store')
      .send(photo.bytes);
  }

  @Post('me/photo')
  @UseGuards(JwtAuthGuard)
  @UseInterceptors(
    FileInterceptor('photo', {
      limits: { fileSize: 5 * 1024 * 1024, files: 1 },
    }),
  )
  async updateProfilePhoto(
    @Req() request: AuthenticatedRequest,
    @UploadedFile() file: UploadedProfilePhoto | undefined,
  ) {
    if (!file?.buffer) {
      throw new BadRequestException('A profile photo is required.');
    }
    return this.profile.updatePhoto(request.user.id, file.buffer);
  }

  @Delete('me/photo')
  @UseGuards(JwtAuthGuard)
  async deleteProfilePhoto(@Req() request: AuthenticatedRequest) {
    return this.profile.deletePhoto(request.user.id);
  }

  @Delete('me')
  @UseGuards(JwtAuthGuard)
  async closeAccount(@Req() request: AuthenticatedRequest) {
    return this.profile.closeAccount(request.user.id);
  }
}
