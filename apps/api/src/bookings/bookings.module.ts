import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module.js';
import { MessagesModule } from '../messages/messages.module.js';
import { PrismaModule } from '../prisma/prisma.module.js';
import { BookingExpirationService } from './booking-expiration.service.js';
import { BookingDeliveryService } from './booking-delivery.service.js';
import { DeliveryCodeEmailService } from './delivery-code-email.service.js';
import {
  BookingsController,
  MyActivityController,
  MyBookingsController,
} from './bookings.controller.js';
import { BookingsService } from './bookings.service.js';
import { PushNotificationsModule } from '../notifications/push-notifications.module.js';

@Module({
  imports: [AuthModule, MessagesModule, PrismaModule, PushNotificationsModule],
  controllers: [BookingsController, MyBookingsController, MyActivityController],
  providers: [
    BookingsService,
    BookingExpirationService,
    BookingDeliveryService,
    DeliveryCodeEmailService,
  ],
  exports: [BookingsService],
})
export class BookingsModule {}
