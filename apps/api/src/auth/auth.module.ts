import { Module } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtModule } from '@nestjs/jwt';
import { PrismaModule } from '../prisma/prisma.module.js';
import { AuthController } from './auth.controller.js';
import { AuthService } from './auth.service.js';
import { JwtAuthGuard } from './jwt-auth.guard.js';
import { MeController } from './me.controller.js';
import { OtpEmailService } from './otp-email.service.js';
import { ProfileRetentionService } from './profile-retention.service.js';
import { ProfileService } from './profile.service.js';
import { PushNotificationsModule } from '../notifications/push-notifications.module.js';

const JWT_ISSUER = 'safarbag-api';
const JWT_AUDIENCE = 'safarbag-clients';

@Module({
  imports: [
    PrismaModule,
    PushNotificationsModule,
    JwtModule.registerAsync({
      inject: [ConfigService],
      useFactory: (config: ConfigService) => ({
        secret: config.getOrThrow<string>('JWT_ACCESS_SECRET'),
        signOptions: {
          algorithm: 'HS256' as const,
          expiresIn: 15 * 60,
          issuer: JWT_ISSUER,
          audience: JWT_AUDIENCE,
        },
      }),
    }),
  ],
  controllers: [AuthController, MeController],
  providers: [
    AuthService,
    JwtAuthGuard,
    OtpEmailService,
    ProfileService,
    ProfileRetentionService,
  ],
  exports: [AuthService, JwtAuthGuard, JwtModule],
})
export class AuthModule {}
