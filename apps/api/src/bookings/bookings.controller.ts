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
import type { AuthenticatedRequest } from '../auth/authenticated-request.js';
import { JwtAuthGuard } from '../auth/jwt-auth.guard.js';
import { BookingDeliveryService } from './booking-delivery.service.js';
import { BookingsService } from './bookings.service.js';
import {
  ConfirmDeliveryDto,
  OpenBookingDisputeDto,
} from './dto/delivery-code.dto.js';
import { CreateBookingDto } from './dto/create-booking.dto.js';
import { ListBookingsDto } from './dto/list-bookings.dto.js';

@Controller('bookings')
@UseGuards(JwtAuthGuard)
export class BookingsController {
  constructor(
    private readonly bookings: BookingsService,
    private readonly delivery: BookingDeliveryService,
  ) {}

  @Post()
  request(
    @Req() request: AuthenticatedRequest,
    @Body() body: CreateBookingDto,
  ) {
    return this.bookings.request(request.user.id, body);
  }

  @Get(':id')
  getById(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Req() request: AuthenticatedRequest,
  ) {
    return this.bookings.findById(id, request.user.id);
  }

  @Post(':id/accept')
  @HttpCode(HttpStatus.OK)
  accept(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Req() request: AuthenticatedRequest,
  ) {
    return this.bookings.accept(id, request.user.id);
  }

  @Post(':id/reject')
  @HttpCode(HttpStatus.OK)
  reject(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Req() request: AuthenticatedRequest,
  ) {
    return this.bookings.reject(id, request.user.id);
  }

  @Post(':id/cancel')
  @HttpCode(HttpStatus.OK)
  cancel(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Req() request: AuthenticatedRequest,
  ) {
    return this.bookings.cancel(id, request.user.id);
  }

  @Post(':id/pickup')
  @HttpCode(HttpStatus.OK)
  confirmPickup(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Req() request: AuthenticatedRequest,
  ) {
    return this.delivery.confirmPickup(id, request.user.id);
  }

  @Post(':id/confirm-delivery')
  @HttpCode(HttpStatus.OK)
  confirmDelivery(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Req() request: AuthenticatedRequest,
    @Body() body: ConfirmDeliveryDto,
  ) {
    return this.delivery.confirmDelivery(id, request.user.id, body.code);
  }

  @Post(':id/delivery-code/resend')
  @HttpCode(HttpStatus.OK)
  resendDeliveryCode(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Req() request: AuthenticatedRequest,
  ) {
    return this.delivery.resendCode(id, request.user.id);
  }

  @Post(':id/disputes')
  @HttpCode(HttpStatus.OK)
  openDispute(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Req() request: AuthenticatedRequest,
    @Body() body: OpenBookingDisputeDto,
  ) {
    return this.delivery.openDispute(id, request.user.id, body);
  }
}

@Controller('me/bookings')
@UseGuards(JwtAuthGuard)
export class MyBookingsController {
  constructor(private readonly bookings: BookingsService) {}

  @Get('sent')
  findSent(
    @Req() request: AuthenticatedRequest,
    @Query() pagination: ListBookingsDto,
  ) {
    return this.bookings.findSent(request.user.id, pagination);
  }

  @Get('received')
  findReceived(
    @Req() request: AuthenticatedRequest,
    @Query() pagination: ListBookingsDto,
  ) {
    return this.bookings.findReceived(request.user.id, pagination);
  }
}
