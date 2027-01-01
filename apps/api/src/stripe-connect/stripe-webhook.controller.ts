import {
  BadRequestException,
  Controller,
  Headers,
  Post,
  Req,
} from '@nestjs/common';
import type { RawBodyRequest } from '@nestjs/common';
import type { Request } from 'express';
import { StripeConnectService } from './stripe-connect.service.js';

@Controller('stripe/webhook')
export class StripeWebhookController {
  constructor(private readonly stripeConnect: StripeConnectService) {}

  @Post()
  handle(
    @Req() request: RawBodyRequest<Request>,
    @Headers('stripe-signature') signature?: string,
  ) {
    if (!request.rawBody || !signature) {
      throw new BadRequestException(
        'A raw Stripe webhook payload and signature are required.',
      );
    }
    return this.stripeConnect.handleWebhook(request.rawBody, signature);
  }
}
