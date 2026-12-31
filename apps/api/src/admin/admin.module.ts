import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module.js';
import { BookingsModule } from '../bookings/bookings.module.js';
import { PrismaModule } from '../prisma/prisma.module.js';
import { AdminSessionGuard } from './admin-auth.guard.js';
import { AdminAuthController, AdminController } from './admin.controller.js';
import { AdminService } from './admin.service.js';
import { PushNotificationsModule } from '../notifications/push-notifications.module.js';

@Module({
  imports: [AuthModule, BookingsModule, PrismaModule, PushNotificationsModule],
  controllers: [AdminAuthController, AdminController],
  providers: [AdminService, AdminSessionGuard],
})
export class AdminModule {}
