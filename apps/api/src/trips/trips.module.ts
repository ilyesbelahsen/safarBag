import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module.js';
import { PrismaModule } from '../prisma/prisma.module.js';
import { MyTripsController, TripsController } from './trips.controller.js';
import { TripsService } from './trips.service.js';

@Module({
  imports: [AuthModule, PrismaModule],
  controllers: [TripsController, MyTripsController],
  providers: [TripsService],
  exports: [TripsService],
})
export class TripsModule {}
