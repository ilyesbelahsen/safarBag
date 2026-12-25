import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module.js';
import { PrismaModule } from '../prisma/prisma.module.js';
import { BookingExpirationService } from './booking-expiration.service.js';
import {
  BookingsController,
  MyBookingsController,
} from './bookings.controller.js';
import { BookingsService } from './bookings.service.js';

@Module({
  imports: [AuthModule, PrismaModule],
  controllers: [BookingsController, MyBookingsController],
  providers: [BookingsService, BookingExpirationService],
  exports: [BookingsService],
})
export class BookingsModule {}
