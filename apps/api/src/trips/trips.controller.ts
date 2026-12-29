import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Patch,
  ParseUUIDPipe,
  Post,
  Query,
  Req,
  Res,
  UseGuards,
} from '@nestjs/common';
import type { Response } from 'express';
import type { AuthenticatedRequest } from '../auth/authenticated-request.js';
import { JwtAuthGuard } from '../auth/jwt-auth.guard.js';
import { CreateTripDto } from './dto/create-trip.dto.js';
import { MyTripsQueryDto } from './dto/my-trips-query.dto.js';
import { SearchTripsDto } from './dto/search-trips.dto.js';
import {
  TripOptionQuoteDto,
  TripPriceQueryDto,
} from './dto/trip-price-query.dto.js';
import { QuoteLuggageDto } from './dto/quote-luggage.dto.js';
import { TripsService } from './trips.service.js';

@Controller('trips')
export class TripsController {
  constructor(private readonly trips: TripsService) {}

  @Get('search')
  search(@Query() query: SearchTripsDto) {
    return this.trips.search(query);
  }

  @Get(':id/quote')
  quoteOption(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Query() query: TripOptionQuoteDto,
  ) {
    return this.trips.quoteOption(id, query);
  }

  @Post(':id/quote')
  @HttpCode(HttpStatus.OK)
  quoteLuggageBundle(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Body() body: QuoteLuggageDto,
  ) {
    return this.trips.quoteLuggageBundle(id, body);
  }

  @Post()
  @UseGuards(JwtAuthGuard)
  create(@Req() request: AuthenticatedRequest, @Body() body: CreateTripDto) {
    return this.trips.create(request.user.id, body);
  }

  @Post(':id/cancel')
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  cancel(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Req() request: AuthenticatedRequest,
  ) {
    return this.trips.cancel(id, request.user.id);
  }

  @Patch(':id')
  @UseGuards(JwtAuthGuard)
  update(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Req() request: AuthenticatedRequest,
    @Body() body: CreateTripDto,
  ) {
    return this.trips.update(id, request.user.id, body);
  }

  @Get(':id')
  getById(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Query() query: TripPriceQueryDto,
  ) {
    return this.trips.getPublicById(
      id,
      query.grams,
      query.luggageTypes,
      query.luggage,
    );
  }
}

@Controller('me/trips')
export class MyTripsController {
  constructor(private readonly trips: TripsService) {}

  @Get()
  @UseGuards(JwtAuthGuard)
  findMyTrips(
    @Req() request: AuthenticatedRequest,
    @Query() query: MyTripsQueryDto,
  ) {
    return this.trips.findMyTrips(request.user.id, query);
  }

  @Get(':id')
  @UseGuards(JwtAuthGuard)
  findMyTrip(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Req() request: AuthenticatedRequest,
  ) {
    return this.trips.findMyTrip(id, request.user.id);
  }
}

@Controller('travelers')
export class PublicTravelersController {
  constructor(private readonly trips: TripsService) {}

  @Get(':id')
  getPublicProfile(@Param('id', new ParseUUIDPipe()) id: string) {
    return this.trips.getPublicTraveler(id);
  }

  @Get(':id/photo')
  async getPublicPhoto(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Res() response: Response,
  ): Promise<void> {
    const photo = await this.trips.getPublicTravelerPhoto(id);
    response
      .setHeader('Content-Type', photo.contentType)
      .setHeader('Cache-Control', 'public, max-age=3600')
      .setHeader('X-Content-Type-Options', 'nosniff')
      .send(photo.bytes);
  }
}
