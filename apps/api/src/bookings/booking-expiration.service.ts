import { Injectable } from '@nestjs/common';
import { Cron, CronExpression } from '@nestjs/schedule';
import { BookingStatus } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';

@Injectable()
export class BookingExpirationService {
  constructor(private readonly prisma: PrismaService) {}

  @Cron(CronExpression.EVERY_MINUTE)
  async expireDueBookings(): Promise<void> {
    await this.prisma.booking.updateMany({
      where: {
        status: BookingStatus.REQUESTED,
        expiresAt: { lte: new Date() },
      },
      data: { status: BookingStatus.EXPIRED },
    });
  }

  async expireBookingIfDue(id: string): Promise<void> {
    await this.prisma.booking.updateMany({
      where: {
        id,
        status: BookingStatus.REQUESTED,
        expiresAt: { lte: new Date() },
      },
      data: { status: BookingStatus.EXPIRED },
    });
  }

  async expireSentBookingsIfDue(senderId: string): Promise<void> {
    await this.prisma.booking.updateMany({
      where: {
        senderId,
        status: BookingStatus.REQUESTED,
        expiresAt: { lte: new Date() },
      },
      data: { status: BookingStatus.EXPIRED },
    });
  }

  async expireReceivedBookingsIfDue(travelerId: string): Promise<void> {
    await this.prisma.booking.updateMany({
      where: {
        status: BookingStatus.REQUESTED,
        expiresAt: { lte: new Date() },
        trip: { travelerId },
      },
      data: { status: BookingStatus.EXPIRED },
    });
  }
}
