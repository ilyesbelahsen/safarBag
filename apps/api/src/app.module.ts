import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { APP_GUARD } from '@nestjs/core';
import { ScheduleModule } from '@nestjs/schedule';
import { ThrottlerGuard, ThrottlerModule } from '@nestjs/throttler';
import { AppController } from './app.controller.js';
import { AuthModule } from './auth/auth.module.js';
import { BookingsModule } from './bookings/bookings.module.js';
import { validateEnvironment } from './config/environment.js';
import { MessagesModule } from './messages/messages.module.js';
import { TripsModule } from './trips/trips.module.js';
import { AdminModule } from './admin/admin.module.js';
import { PushNotificationsModule } from './notifications/push-notifications.module.js';
import { ReviewsModule } from './reviews/reviews.module.js';
import { StripeConnectModule } from './stripe-connect/stripe-connect.module.js';

@Module({
  imports: [
    ConfigModule.forRoot({
      isGlobal: true,
      cache: true,
      validate: validateEnvironment,
    }),
    ThrottlerModule.forRoot([{ ttl: 60_000, limit: 100 }]),
    ScheduleModule.forRoot(),
    AuthModule,
    AdminModule,
    BookingsModule,
    MessagesModule,
    TripsModule,
    ReviewsModule,
    PushNotificationsModule,
    StripeConnectModule,
  ],
  controllers: [AppController],
  providers: [{ provide: APP_GUARD, useClass: ThrottlerGuard }],
})
export class AppModule {}
