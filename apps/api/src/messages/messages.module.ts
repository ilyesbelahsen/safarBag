import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module.js';
import { PrismaModule } from '../prisma/prisma.module.js';
import {
  BookingMessageReportsController,
  BookingMessagesController,
  MyMessagesController,
} from './messages.controller.js';
import { MessagesService } from './messages.service.js';

@Module({
  imports: [AuthModule, PrismaModule],
  controllers: [
    MyMessagesController,
    BookingMessagesController,
    BookingMessageReportsController,
  ],
  providers: [MessagesService],
})
export class MessagesModule {}
