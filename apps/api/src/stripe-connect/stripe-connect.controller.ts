import {
  Body,
  Controller,
  Get,
  Post,
  Req,
  UseGuards,
} from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/authenticated-request.js';
import { JwtAuthGuard } from '../auth/jwt-auth.guard.js';
import { CreateConnectPayoutAccountDto } from './dto/create-connect-payout-account.dto.js';
import { StripeConnectService } from './stripe-connect.service.js';

@Controller('me/stripe-account')
@UseGuards(JwtAuthGuard)
export class StripeConnectController {
  constructor(private readonly stripeConnect: StripeConnectService) {}

  @Get()
  getStatus(@Req() request: AuthenticatedRequest) {
    return this.stripeConnect.getPayoutAccountStatus(request.user.id);
  }

  @Post()
  create(
    @Req() request: AuthenticatedRequest,
    @Body() input: CreateConnectPayoutAccountDto,
  ) {
    return this.stripeConnect.createPayoutAccount(
      request.user.id,
      request.user.email,
      input.country,
    );
  }

  @Post('onboarding-session')
  createOnboardingSession(@Req() request: AuthenticatedRequest) {
    return this.stripeConnect.createOnboardingSession(request.user.id);
  }
}
