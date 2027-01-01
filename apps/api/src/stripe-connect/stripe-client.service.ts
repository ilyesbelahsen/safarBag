import { Injectable, ServiceUnavailableException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import Stripe from 'stripe';

@Injectable()
export class StripeClientService {
  private client: Stripe | null = null;

  constructor(private readonly config: ConfigService) {}

  getClient(): Stripe {
    const secretKey = this.config.get<string>('STRIPE_SECRET_KEY');
    if (!secretKey) {
      throw new ServiceUnavailableException(
        'Stripe Connect test configuration is unavailable.',
      );
    }

    return (this.client ??= new Stripe(secretKey, { maxNetworkRetries: 2 }));
  }

  getPublishableKey(): string {
    const publishableKey = this.config.get<string>('STRIPE_PUBLISHABLE_KEY');
    if (!publishableKey) {
      throw new ServiceUnavailableException(
        'Stripe Connect test configuration is unavailable.',
      );
    }
    return publishableKey;
  }

  getWebhookSecret(): string {
    const webhookSecret = this.config.get<string>('STRIPE_WEBHOOK_SECRET');
    if (!webhookSecret) {
      throw new ServiceUnavailableException(
        'Stripe Connect test configuration is unavailable.',
      );
    }
    return webhookSecret;
  }

  getSupportedCountries(): string[] {
    const countries = this.config.get<string>(
      'STRIPE_CONNECT_ACCOUNT_COUNTRIES',
    );
    if (!countries) {
      throw new ServiceUnavailableException(
        'Stripe Connect test configuration is unavailable.',
      );
    }
    return countries.split(',').map((country) => country.trim());
  }
}
