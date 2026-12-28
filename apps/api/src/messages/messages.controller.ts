import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { Throttle } from '@nestjs/throttler';
import type { AuthenticatedRequest } from '../auth/authenticated-request.js';
import { JwtAuthGuard } from '../auth/jwt-auth.guard.js';
import { CreateMessageReportDto } from './dto/create-message-report.dto.js';
import { ListConversationsDto } from './dto/list-conversations.dto.js';
import { ListMessagesDto } from './dto/list-messages.dto.js';
import { SendMessageDto } from './dto/send-message.dto.js';
import { MessagesService } from './messages.service.js';

@Controller('me/messages')
@UseGuards(JwtAuthGuard)
export class MyMessagesController {
  constructor(private readonly messages: MessagesService) {}

  @Get('conversations')
  listConversations(
    @Req() request: AuthenticatedRequest,
    @Query() pagination: ListConversationsDto,
  ) {
    return this.messages.listConversations(request.user.id, pagination);
  }

  @Post('trips/:tripId/conversation')
  @Throttle({ default: { limit: 20, ttl: 60_000 } })
  openTripConversation(
    @Param('tripId', new ParseUUIDPipe()) tripId: string,
    @Req() request: AuthenticatedRequest,
  ) {
    return this.messages.openTripConversation(request.user.id, tripId);
  }
}

@Controller('messages/conversations/:conversationId')
@UseGuards(JwtAuthGuard)
export class ConversationMessagesController {
  constructor(private readonly messages: MessagesService) {}

  @Get('messages')
  list(
    @Param('conversationId', new ParseUUIDPipe()) conversationId: string,
    @Req() request: AuthenticatedRequest,
    @Query() pagination: ListMessagesDto,
  ) {
    return this.messages.listMessages(
      conversationId,
      request.user.id,
      pagination,
    );
  }

  @Post('messages')
  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  send(
    @Param('conversationId', new ParseUUIDPipe()) conversationId: string,
    @Req() request: AuthenticatedRequest,
    @Body() body: SendMessageDto,
  ) {
    return this.messages.send(conversationId, request.user.id, body);
  }

  @Post('reports')
  @Throttle({ default: { limit: 20, ttl: 60_000 } })
  report(
    @Param('conversationId', new ParseUUIDPipe()) conversationId: string,
    @Req() request: AuthenticatedRequest,
    @Body() body: CreateMessageReportDto,
  ) {
    return this.messages.report(conversationId, request.user.id, body);
  }

  @Post('block')
  @HttpCode(HttpStatus.OK)
  block(
    @Param('conversationId', new ParseUUIDPipe()) conversationId: string,
    @Req() request: AuthenticatedRequest,
  ) {
    return this.messages.block(conversationId, request.user.id);
  }
}

@Controller('bookings/:bookingId/messages')
@UseGuards(JwtAuthGuard)
export class BookingMessagesController {
  constructor(private readonly messages: MessagesService) {}

  @Get()
  list(
    @Param('bookingId', new ParseUUIDPipe()) bookingId: string,
    @Req() request: AuthenticatedRequest,
    @Query() pagination: ListMessagesDto,
  ) {
    return this.messages.listBookingMessages(
      bookingId,
      request.user.id,
      pagination,
    );
  }

  @Post()
  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  send(
    @Param('bookingId', new ParseUUIDPipe()) bookingId: string,
    @Req() request: AuthenticatedRequest,
    @Body() body: SendMessageDto,
  ) {
    return this.messages.sendBookingMessage(bookingId, request.user.id, body);
  }
}

@Controller('bookings/:bookingId/reports')
@UseGuards(JwtAuthGuard)
export class BookingMessageReportsController {
  constructor(private readonly messages: MessagesService) {}

  @Post()
  @Throttle({ default: { limit: 20, ttl: 60_000 } })
  report(
    @Param('bookingId', new ParseUUIDPipe()) bookingId: string,
    @Req() request: AuthenticatedRequest,
    @Body() body: CreateMessageReportDto,
  ) {
    return this.messages.reportBookingMessage(
      bookingId,
      request.user.id,
      body,
    );
  }
}
