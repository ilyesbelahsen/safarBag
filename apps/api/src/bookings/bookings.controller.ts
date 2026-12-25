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
import { BookingsService } from './bookings.service.js';
import { CreateBookingDto } from './dto/create-booking.dto.js';
import { ListBookingsDto } from './dto/list-bookings.dto.js';

@Controller('bookings')
@UseGuards(JwtAuthGuard)
export class BookingsController {
  constructor(private readonly bookings: BookingsService) {}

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
