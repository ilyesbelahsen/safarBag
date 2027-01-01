import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  Req,
  UseGuards,
} from '@nestjs/common';
import { Throttle } from '@nestjs/throttler';
import type { AuthenticatedRequest } from '../auth/authenticated-request.js';
import { JwtAuthGuard } from '../auth/jwt-auth.guard.js';
import { CreateReviewDto } from './dto/create-review.dto.js';
import { CreateReviewReportDto } from './dto/create-review-report.dto.js';
import { ReviewsService } from './reviews.service.js';

@Controller('me/reviews')
@UseGuards(JwtAuthGuard)
export class MyReviewsController {
  constructor(private readonly reviews: ReviewsService) {}

  @Get('received')
  listReceived(@Req() request: AuthenticatedRequest) {
    return this.reviews.listReceived(request.user.id);
  }

  @Get('given')
  listGiven(@Req() request: AuthenticatedRequest) {
    return this.reviews.listGiven(request.user.id);
  }

  @Get('bookings/:bookingId/status')
  getBookingStatus(
    @Param('bookingId', new ParseUUIDPipe()) bookingId: string,
    @Req() request: AuthenticatedRequest,
  ) {
    return this.reviews.getBookingStatus(request.user.id, bookingId);
  }

  @Post('bookings/:bookingId')
  @Throttle({ default: { limit: 10, ttl: 60_000 } })
  create(
    @Param('bookingId', new ParseUUIDPipe()) bookingId: string,
    @Req() request: AuthenticatedRequest,
    @Body() body: CreateReviewDto,
  ) {
    return this.reviews.create(request.user.id, bookingId, body);
  }
}

@Controller('reviews')
@UseGuards(JwtAuthGuard)
export class ReviewsController {
  constructor(private readonly reviews: ReviewsService) {}

  @Post(':reviewId/reports')
  @Throttle({ default: { limit: 5, ttl: 60_000 } })
  report(
    @Param('reviewId', new ParseUUIDPipe()) reviewId: string,
    @Req() request: AuthenticatedRequest,
    @Body() body: CreateReviewReportDto,
  ) {
    return this.reviews.report(request.user.id, reviewId, body);
  }
}

@Controller('travelers')
export class PublicTravelerReviewsController {
  constructor(private readonly reviews: ReviewsService) {}

  @Get(':travelerId/reviews')
  listReceived(@Param('travelerId', new ParseUUIDPipe()) travelerId: string) {
    return this.reviews.listPublicReceived(travelerId);
  }
}
