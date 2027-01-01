import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module.js';
import { PrismaModule } from '../prisma/prisma.module.js';
import { StripeClientService } from './stripe-client.service.js';
import { StripeConnectController } from './stripe-connect.controller.js';
import { StripeConnectService } from './stripe-connect.service.js';
import { StripeWebhookController } from './stripe-webhook.controller.js';

@Module({
  imports: [AuthModule, PrismaModule],
  controllers: [StripeConnectController, StripeWebhookController],
  providers: [StripeClientService, StripeConnectService],
})
export class StripeConnectModule {}
