import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module.js';
import { PrismaModule } from '../prisma/prisma.module.js';
import {
  BookingMessageReportsController,
  BookingMessagesController,
  ConversationMessagesController,
  MyMessagesController,
} from './messages.controller.js';
import { MessagesService } from './messages.service.js';
import { PushNotificationsModule } from '../notifications/push-notifications.module.js';

@Module({
  imports: [AuthModule, PrismaModule, PushNotificationsModule],
  controllers: [
    MyMessagesController,
    BookingMessagesController,
    BookingMessageReportsController,
    ConversationMessagesController,
  ],
  providers: [MessagesService],
  exports: [MessagesService],
})
export class MessagesModule {}
