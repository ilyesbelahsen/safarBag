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
import { CreateTripDto } from './dto/create-trip.dto.js';
import { MyTripsQueryDto } from './dto/my-trips-query.dto.js';
import { SearchTripsDto } from './dto/search-trips.dto.js';
import { TripsService } from './trips.service.js';

@Controller('trips')
export class TripsController {
  constructor(private readonly trips: TripsService) {}

  @Get('search')
  search(@Query() query: SearchTripsDto) {
    return this.trips.search(query);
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

  @Get(':id')
  getById(@Param('id', new ParseUUIDPipe()) id: string) {
    return this.trips.getPublicById(id);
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
}
