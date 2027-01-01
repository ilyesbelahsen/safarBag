import {
  Body,
  Controller,
  Delete,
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
import type { Request } from 'express';
import { AdminSessionGuard, type AdminRequest } from './admin-auth.guard.js';
import { AdminService } from './admin.service.js';
import { AdminDisputeActionDto } from './dto/admin-dispute-action.dto.js';
import { AdminLoginDto } from './dto/admin-login.dto.js';
import { AdminReasonDto } from './dto/admin-reason.dto.js';
import { AdminReportActionDto } from './dto/admin-report-action.dto.js';
import { AdminReviewReportActionDto } from '../reviews/dto/admin-review-report-action.dto.js';

@Controller('admin/auth')
export class AdminAuthController {
  constructor(private readonly admin: AdminService) {}

  @Post('login')
  @HttpCode(HttpStatus.OK)
  @Throttle({ default: { limit: 5, ttl: 60_000 } })
  login(@Body() body: AdminLoginDto, @Req() request: Request) {
    return this.admin.login(
      body.email,
      body.password,
      request.ip || request.socket.remoteAddress || 'unknown',
    );
  }

  @Get('me')
  @UseGuards(AdminSessionGuard)
  me(@Req() request: AdminRequest) {
    return { id: request.admin.id, email: request.admin.email };
  }

  @Post('logout')
  @UseGuards(AdminSessionGuard)
  @HttpCode(HttpStatus.OK)
  logout(@Req() request: AdminRequest) {
    return this.admin.logout(
      request.admin.id,
      request.admin.email,
      request.adminSessionId,
    );
  }
}

@Controller('admin')
@UseGuards(AdminSessionGuard)
export class AdminController {
  constructor(private readonly admin: AdminService) {}

  @Get('identity')
  listIdentity(@Query('status') status?: string) {
    return this.admin.listIdentity(status);
  }

  @Get('identity/:userId')
  getIdentity(@Param('userId', new ParseUUIDPipe()) userId: string) {
    return this.admin.getIdentity(userId);
  }

  @Post('identity/:userId/verify')
  @HttpCode(HttpStatus.OK)
  verifyIdentity(
    @Param('userId', new ParseUUIDPipe()) userId: string,
    @Req() request: AdminRequest,
  ) {
    return this.admin.reviewIdentity(
      request.admin.id,
      request.admin.email,
      userId,
      true,
    );
  }

  @Post('identity/:userId/reject')
  @HttpCode(HttpStatus.OK)
  rejectIdentity(
    @Param('userId', new ParseUUIDPipe()) userId: string,
    @Req() request: AdminRequest,
    @Body() body: AdminReasonDto,
  ) {
    return this.admin.reviewIdentity(
      request.admin.id,
      request.admin.email,
      userId,
      false,
      body.reason,
    );
  }

  @Get('reports')
  listReports(@Query('status') status?: string) {
    return this.admin.listReports(status);
  }

  @Get('reports/:reportId')
  getReport(@Param('reportId', new ParseUUIDPipe()) reportId: string) {
    return this.admin.getReport(reportId);
  }

  @Post('reports/:reportId/resolve')
  @HttpCode(HttpStatus.OK)
  resolveReport(
    @Param('reportId', new ParseUUIDPipe()) reportId: string,
    @Req() request: AdminRequest,
    @Body() body: AdminReportActionDto,
  ) {
    return this.admin.resolveReport(
      request.admin.id,
      request.admin.email,
      reportId,
      body,
    );
  }

  @Get('review-reports')
  listReviewReports() {
    return this.admin.listReviewReports();
  }

  @Get('review-reports/:reportId')
  getReviewReport(@Param('reportId', new ParseUUIDPipe()) reportId: string) {
    return this.admin.getReviewReport(reportId);
  }

  @Post('review-reports/:reportId/resolve')
  @HttpCode(HttpStatus.OK)
  resolveReviewReport(
    @Param('reportId', new ParseUUIDPipe()) reportId: string,
    @Req() request: AdminRequest,
    @Body() body: AdminReviewReportActionDto,
  ) {
    return this.admin.resolveReviewReport(
      request.admin.id,
      request.admin.email,
      reportId,
      body,
    );
  }

  @Get('disputes')
  listDisputes() {
    return this.admin.listDisputes();
  }

  @Get('disputes/:bookingId')
  getDispute(@Param('bookingId', new ParseUUIDPipe()) bookingId: string) {
    return this.admin.getDispute(bookingId);
  }

  @Post('disputes/:bookingId/close')
  @HttpCode(HttpStatus.OK)
  closeDispute(
    @Param('bookingId', new ParseUUIDPipe()) bookingId: string,
    @Req() request: AdminRequest,
    @Body() body: AdminDisputeActionDto,
  ) {
    return this.admin.closeDispute(
      request.admin.id,
      request.admin.email,
      bookingId,
      body,
    );
  }

  @Get('suspensions')
  listSuspensions(
    @Query('state') state?: string,
    @Query('email') email?: string,
  ) {
    return this.admin.listSuspensions(state, email);
  }

  @Get('suspensions/:userId')
  getSuspension(@Param('userId', new ParseUUIDPipe()) userId: string) {
    return this.admin.getSuspension(userId);
  }

  @Post('suspensions/:userId')
  @HttpCode(HttpStatus.OK)
  suspend(
    @Param('userId', new ParseUUIDPipe()) userId: string,
    @Req() request: AdminRequest,
    @Body() body: AdminReasonDto,
  ) {
    return this.admin.suspend(
      request.admin.id,
      request.admin.email,
      userId,
      body.reason,
    );
  }

  @Delete('suspensions/:userId')
  @HttpCode(HttpStatus.OK)
  reinstate(
    @Param('userId', new ParseUUIDPipe()) userId: string,
    @Req() request: AdminRequest,
  ) {
    return this.admin.reinstate(request.admin.id, request.admin.email, userId);
  }

  @Get('audit')
  listAudit() {
    return this.admin.listAudit();
  }
}
