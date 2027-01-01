import {
  BadRequestException,
  ConflictException,
  Injectable,
  InternalServerErrorException,
  ServiceUnavailableException,
} from '@nestjs/common';
import { Prisma, type ConnectPayoutAccount } from '@prisma/client';
import type Stripe from 'stripe';
import { PrismaService } from '../prisma/prisma.service.js';
import { StripeClientService } from './stripe-client.service.js';

const ACCOUNT_INCLUDES: Stripe.V2.Core.AccountRetrieveParams['include'] = [
  'configuration.recipient',
  'defaults',
  'requirements',
];

type PayoutStatus =
  | 'not_started'
  | 'pending'
  | 'action_required'
  | 'active'
  | 'closed';

// The Stripe API supports this default before the SDK request type does.
type AccountCreateParamsWithRequirementsCollector =
  Stripe.V2.Core.AccountCreateParams & {
    defaults: NonNullable<Stripe.V2.Core.AccountCreateParams['defaults']> & {
      responsibilities: NonNullable<
        NonNullable<
          Stripe.V2.Core.AccountCreateParams['defaults']
        >['responsibilities']
      > & { requirements_collector: 'application' };
    };
  };

@Injectable()
export class StripeConnectService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly stripeClient: StripeClientService,
  ) {}

  async getPayoutAccountStatus(userId: string) {
    const localAccount = await this.prisma.connectPayoutAccount.findUnique({
      where: { userId },
    });

    if (!localAccount) {
      return this.toResponse(null, 'not_started', null);
    }

    if (!localAccount.stripeAccountId) {
      return this.toResponse(localAccount, 'not_started', null);
    }

    const stripeAccount = await this.retrieveAccount(
      localAccount.stripeAccountId,
    );
    const transferStatus = this.getTransferCapabilityStatus(stripeAccount);
    const payoutStatus = this.toPayoutStatus(
      transferStatus,
      stripeAccount.closed === true,
    );

    const updatedAccount = await this.prisma.connectPayoutAccount.update({
      where: { userId },
      data: { transferCapabilityStatus: transferStatus, payoutStatus },
    });
    return this.toResponse(updatedAccount, payoutStatus, transferStatus);
  }

  async createPayoutAccount(userId: string, email: string, country: string) {
    const allowedCountries = this.stripeClient.getSupportedCountries();
    if (!allowedCountries.includes(country)) {
      throw new BadRequestException(
        'The selected payout country is not enabled.',
      );
    }

    let localAccount = await this.prisma.connectPayoutAccount.findUnique({
      where: { userId },
    });
    if (localAccount && localAccount.country !== country) {
      throw new ConflictException(
        'The payout country cannot be changed after account creation.',
      );
    }

    if (!localAccount) {
      try {
        localAccount = await this.prisma.connectPayoutAccount.create({
          data: { userId, country },
        });
      } catch (error) {
        if (
          !(error instanceof Prisma.PrismaClientKnownRequestError) ||
          error.code !== 'P2002'
        ) {
          throw error;
        }
        localAccount = await this.prisma.connectPayoutAccount.findUnique({
          where: { userId },
        });
      }
    }

    if (!localAccount) {
      throw new InternalServerErrorException(
        'The payout account could not be initialized.',
      );
    }
    if (localAccount.country !== country) {
      throw new ConflictException(
        'The payout country cannot be changed after account creation.',
      );
    }
    if (localAccount.payoutStatus === 'closed') {
      throw new ConflictException(
        'The connected payout account has been closed.',
      );
    }

    if (!localAccount.stripeAccountId) {
      const accountParams: AccountCreateParamsWithRequirementsCollector = {
        contact_email: email,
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
            requirements_collector: 'application',
          },
        },
        identity: { country, entity_type: 'individual' },
        include: ['configuration.recipient', 'defaults', 'requirements'],
        metadata: { safarbag_user_id: userId },
      };
      const stripeAccount = await this.stripeClient
        .getClient()
        .v2.core.accounts.create(accountParams, {
          idempotencyKey: `safarbag-payout-account-${userId}`,
        });

      if (stripeAccount.livemode) {
        throw new ServiceUnavailableException(
          'Stripe returned a live-mode account; test-only mode is enforced.',
        );
      }

      const transferStatus = this.getTransferCapabilityStatus(stripeAccount);
      const payoutStatus = this.toPayoutStatus(
        transferStatus,
        stripeAccount.closed === true,
      );
      localAccount = await this.prisma.connectPayoutAccount.update({
        where: { userId },
        data: {
          stripeAccountId: stripeAccount.id,
          transferCapabilityStatus: transferStatus,
          payoutStatus,
        },
      });
    }

    return this.toResponse(
      localAccount,
      localAccount.payoutStatus as PayoutStatus,
      localAccount.transferCapabilityStatus,
    );
  }

  async createOnboardingSession(userId: string) {
    const localAccount = await this.prisma.connectPayoutAccount.findUnique({
      where: { userId },
    });
    if (!localAccount?.stripeAccountId) {
      throw new ConflictException(
        'Create the payout account before starting onboarding.',
      );
    }
    if (localAccount.payoutStatus === 'closed') {
      throw new ConflictException(
        'The connected payout account has been closed.',
      );
    }

    const session = await this.stripeClient.getClient().accountSessions.create({
      account: localAccount.stripeAccountId,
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
    if (session.livemode) {
      throw new ServiceUnavailableException(
        'Stripe returned a live-mode onboarding session; test-only mode is enforced.',
      );
    }
    return { clientSecret: session.client_secret };
  }

  async handleWebhook(rawBody: Buffer, signature: string) {
    const stripe = this.stripeClient.getClient();
    let notification: Stripe.V2.Core.EventNotification;
    try {
      notification = stripe.parseEventNotification(
        rawBody,
        signature,
        this.stripeClient.getWebhookSecret(),
      );
    } catch (error) {
      if (error instanceof Error) {
        throw new BadRequestException(
          'The Stripe webhook signature or payload is invalid.',
        );
      }
      throw error;
    }

    if (notification.livemode) {
      throw new BadRequestException(
        'Live-mode Stripe events are not accepted.',
      );
    }

    const accountId = this.getRelatedAccountId(notification);
    const stripeAccount = accountId
      ? await this.retrieveAccount(accountId)
      : null;
    const transferStatus = stripeAccount
      ? this.getTransferCapabilityStatus(stripeAccount)
      : null;
    const payoutStatus = stripeAccount
      ? this.toPayoutStatus(transferStatus, stripeAccount.closed === true)
      : null;

    const inserted = await this.prisma.$transaction(async (transaction) => {
      const result = await transaction.stripeWebhookEvent.createMany({
        data: { id: notification.id, type: notification.type },
        skipDuplicates: true,
      });
      if (result.count === 0) return false;

      if (accountId && transferStatus && payoutStatus) {
        await transaction.connectPayoutAccount.updateMany({
          where: { stripeAccountId: accountId },
          data: {
            transferCapabilityStatus: transferStatus,
            payoutStatus,
          },
        });
      }
      return true;
    });

    return { received: true, duplicate: !inserted };
  }

  private async retrieveAccount(accountId: string) {
    const account = await this.stripeClient
      .getClient()
      .v2.core.accounts.retrieve(accountId, { include: ACCOUNT_INCLUDES });
    if (account.livemode) {
      throw new ServiceUnavailableException(
        'Stripe returned a live-mode account; test-only mode is enforced.',
      );
    }
    return account;
  }

  private getRelatedAccountId(
    notification: Stripe.V2.Core.EventNotification,
  ): string | null {
    const isAccountEvent =
      notification.type === 'v2.core.account.updated' ||
      notification.type === 'v2.core.account.closed' ||
      notification.type.startsWith('v2.core.account[configuration.recipient]');
    if (!isAccountEvent || !('related_object' in notification)) return null;
    const relatedObject = notification.related_object;
    if (
      !relatedObject ||
      !('id' in relatedObject) ||
      typeof relatedObject.id !== 'string'
    ) {
      return null;
    }
    return relatedObject.id;
  }

  private getTransferCapabilityStatus(
    account: Stripe.V2.Core.Account,
  ): string {
    return (
      account.configuration?.recipient?.capabilities?.stripe_balance
        ?.stripe_transfers?.status ?? 'pending'
    );
  }

  private toPayoutStatus(
    transferStatus: string | null,
    closed: boolean,
  ): PayoutStatus {
    if (closed) return 'closed';
    if (transferStatus === 'active') return 'active';
    if (
      transferStatus === 'restricted' ||
      transferStatus === 'rejected' ||
      transferStatus === 'unsupported'
    ) {
      return 'action_required';
    }
    return 'pending';
  }

  private toResponse(
    account: ConnectPayoutAccount | null,
    payoutStatus: PayoutStatus,
    transferCapabilityStatus: string | null,
  ) {
    return {
      status: payoutStatus,
      country: account?.country ?? null,
      transferCapabilityStatus,
      supportedCountries: this.stripeClient.getSupportedCountries(),
      publishableKey: this.stripeClient.getPublishableKey(),
    };
  }
}
