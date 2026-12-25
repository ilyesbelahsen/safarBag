import { Module } from '@nestjs/common';
import { PrismaModule } from '../prisma/prisma.module.js';
import { BookingsService } from './bookings.service.js';

@Module({
  imports: [PrismaModule],
  providers: [BookingsService],
  exports: [BookingsService],
})
export class BookingsModule {}
