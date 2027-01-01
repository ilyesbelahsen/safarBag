import { BadRequestException } from '@nestjs/common';
import type { PrismaService } from '../prisma/prisma.service.js';
import { StripeClientService } from './stripe-client.service.js';
import { StripeConnectService } from './stripe-connect.service.js';
import type Stripe from 'stripe';
import { beforeEach, describe, expect, it, vi } from 'vitest';

describe('StripeConnectService', () => {
  const account = {
    id: 'acct_test_recipient',
    livemode: false,
    closed: false,
    configuration: {
      recipient: {
        capabilities: {
          stripe_balance: { stripe_transfers: { status: 'active' } },
        },
      },
    },
  } as unknown as Stripe.V2.Core.Account;

  const localAccount = {
    userId: 'user-1',
    country: 'FR',
    stripeAccountId: null,
    payoutStatus: 'not_started',
    transferCapabilityStatus: null,
  };

  let prisma: {
    connectPayoutAccount: {
      create: ReturnType<typeof vi.fn>;
      findUnique: ReturnType<typeof vi.fn>;
      update: ReturnType<typeof vi.fn>;
      updateMany: ReturnType<typeof vi.fn>;
    };
    stripeWebhookEvent: { createMany: ReturnType<typeof vi.fn> };
    $transaction: ReturnType<typeof vi.fn>;
  };
  let transaction: {
    stripeWebhookEvent: { createMany: ReturnType<typeof vi.fn> };
    connectPayoutAccount: { updateMany: ReturnType<typeof vi.fn> };
  };
  let stripe: {
    accountSessions: { create: ReturnType<typeof vi.fn> };
    parseEventNotification: ReturnType<typeof vi.fn>;
    v2: {
      core: {
        accounts: {
          create: ReturnType<typeof vi.fn>;
          retrieve: ReturnType<typeof vi.fn>;
        };
      };
    };
  };
  let service: StripeConnectService;

  beforeEach(() => {
    transaction = {
      stripeWebhookEvent: { createMany: vi.fn() },
      connectPayoutAccount: { updateMany: vi.fn() },
    };
    prisma = {
      connectPayoutAccount: {
        create: vi.fn(),
        findUnique: vi.fn(),
        update: vi.fn(),
        updateMany: vi.fn(),
      },
      stripeWebhookEvent: { createMany: vi.fn() },
      $transaction: vi.fn(
        (callback: (value: typeof transaction) => Promise<unknown>) =>
          callback(transaction),
      ),
    };
    stripe = {
      accountSessions: { create: vi.fn() },
      parseEventNotification: vi.fn(),
      v2: {
        core: {
          accounts: {
            create: vi.fn(),
            retrieve: vi.fn(),
          },
        },
      },
    };
    const stripeClient = {
      getClient: vi.fn(() => stripe),
      getPublishableKey: vi.fn(() => 'pk_test_safarbag'),
      getSupportedCountries: vi.fn(() => ['FR', 'US']),
      getWebhookSecret: vi.fn(() => 'whsec_test'),
    };
    service = new StripeConnectService(
      prisma as unknown as PrismaService,
      stripeClient as unknown as StripeClientService,
    );
  });

  it('creates a recipient with transfer capability only and no account token', async () => {
    prisma.connectPayoutAccount.findUnique.mockResolvedValue(null);
    prisma.connectPayoutAccount.create.mockResolvedValue(localAccount);
    stripe.v2.core.accounts.create.mockResolvedValue(account);
    prisma.connectPayoutAccount.update.mockResolvedValue({
      ...localAccount,
      stripeAccountId: account.id,
      payoutStatus: 'active',
      transferCapabilityStatus: 'active',
    });

    await service.createPayoutAccount('user-1', 'traveler@example.test', 'FR');

    expect(stripe.v2.core.accounts.create).toHaveBeenCalledWith(
      expect.objectContaining({
        configuration: {
          recipient: {
            capabilities: {
              stripe_balance: { stripe_transfers: { requested: true } },
            },
          },
        },
        dashboard: 'none',
        defaults: {
          responsibilities: {
            fees_collector: 'application',
            losses_collector: 'application',
          },
        },
      }),
      { idempotencyKey: 'safarbag-payout-account-user-1' },
    );
    const creationArgs = stripe.v2.core.accounts.create.mock.calls[0][0];
    expect(creationArgs).not.toHaveProperty('account_token');
    expect(creationArgs.configuration).not.toHaveProperty('merchant');
    expect(creationArgs.configuration).toEqual({
      recipient: {
        capabilities: {
          stripe_balance: { stripe_transfers: { requested: true } },
        },
      },
    });
  });

  it('keeps an uncreated Stripe account retryable after a failed create', async () => {
    prisma.connectPayoutAccount.findUnique.mockResolvedValue({
      ...localAccount,
      country: 'FR',
    });

    await expect(service.getPayoutAccountStatus('user-1')).resolves.toMatchObject(
      {
        status: 'not_started',
        country: 'FR',
      },
    );
  });

  it('processes signed account notifications idempotently', async () => {
    const rawBody = Buffer.from('{"id":"evt_test_1"}');
    const notification = {
      id: 'evt_test_1',
      type: 'v2.core.account[configuration.recipient].capability_status_updated',
      livemode: false,
      related_object: { id: account.id },
    };
    stripe.parseEventNotification.mockReturnValue(notification);
    stripe.v2.core.accounts.retrieve.mockResolvedValue(account);
    transaction.stripeWebhookEvent.createMany.mockResolvedValue({ count: 1 });
    transaction.connectPayoutAccount.updateMany.mockResolvedValue({ count: 1 });

    const result = await service.handleWebhook(
      rawBody,
      'stripe-signature',
    );

    expect(result).toEqual({ received: true, duplicate: false });
    expect(stripe.parseEventNotification).toHaveBeenCalledWith(
      rawBody,
      'stripe-signature',
      'whsec_test',
    );
    expect(transaction.connectPayoutAccount.updateMany).toHaveBeenCalledWith({
      where: { stripeAccountId: account.id },
      data: { transferCapabilityStatus: 'active', payoutStatus: 'active' },
    });
  });

  it('does not repeat updates for an already recorded event', async () => {
    stripe.parseEventNotification.mockReturnValue({
      id: 'evt_test_duplicate',
      type: 'v2.core.account.updated',
      livemode: false,
      related_object: { id: account.id },
    });
    stripe.v2.core.accounts.retrieve.mockResolvedValue(account);
    transaction.stripeWebhookEvent.createMany.mockResolvedValue({ count: 0 });

    const result = await service.handleWebhook(
      Buffer.from('{"id":"evt_test_duplicate"}'),
      'stripe-signature',
    );

    expect(result).toEqual({ received: true, duplicate: true });
    expect(transaction.connectPayoutAccount.updateMany).not.toHaveBeenCalled();
  });

  it('creates embedded onboarding without requiring Stripe user authentication', async () => {
    prisma.connectPayoutAccount.findUnique.mockResolvedValue({
      ...localAccount,
      stripeAccountId: account.id,
      payoutStatus: 'pending',
    });
    stripe.accountSessions.create.mockResolvedValue({
      client_secret: 'cs_test_onboarding',
      livemode: false,
    });

    await expect(service.createOnboardingSession('user-1')).resolves.toEqual({
      clientSecret: 'cs_test_onboarding',
    });
    expect(stripe.accountSessions.create).toHaveBeenCalledWith({
      account: account.id,
      components: {
        account_onboarding: {
          enabled: true,
          features: {
            external_account_collection: true,
            disable_stripe_user_authentication: true,
          },
        },
      },
    });
  });

  it('rejects webhooks with invalid signatures', async () => {
    stripe.parseEventNotification.mockImplementation(() => {
      throw new Error('signature error');
    });

    await expect(
      service.handleWebhook(Buffer.from('{}'), 'invalid-signature'),
    ).rejects.toBeInstanceOf(BadRequestException);
  });

  it('rejects live-mode webhook events', async () => {
    stripe.parseEventNotification.mockReturnValue({
      id: 'evt_live',
      type: 'v2.core.account.updated',
      livemode: true,
      related_object: { id: account.id },
    });

    await expect(
      service.handleWebhook(Buffer.from('{"id":"evt_live"}'), 'signature'),
    ).rejects.toBeInstanceOf(BadRequestException);
    expect(prisma.$transaction).not.toHaveBeenCalled();
  });
});
