import { BadRequestException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { ParcelCategory, UserIdentityStatus } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import { BookingExpirationService } from './booking-expiration.service.js';
import { BookingsService } from './bookings.service.js';
import { MessagesService } from '../messages/messages.service.js';
import { PushNotificationsService } from '../notifications/push-notifications.service.js';

describe('BookingsService request validation', () => {
  const transaction = vi.fn();
  const prisma = { $transaction: transaction } as unknown as PrismaService;
  const expiration = {} as BookingExpirationService;
  const messages = {} as MessagesService;
  const pushNotifications = {
    enqueue: vi.fn().mockResolvedValue({ id: 'notification-id' }),
  } as unknown as PushNotificationsService;
  const config = new ConfigService({
    BOOKING_FEE_RATE_BASIS_POINTS: '1500',
  });

  describe('BookingsService participant response', () => {
    it('includes the public traveler rating fields expected by mobile clients', async () => {
      const booking = {
        id: 'booking-1',
        tripId: 'trip-1',
        trip: {
          travelerId: 'traveler-1',
          traveler: {
            id: 'traveler-1',
            firstName: 'Traveler',
            name: null,
            description: null,
            identityStatus: UserIdentityStatus.VERIFIED,
            photoContentType: null,
            deletedAt: null,
          },
        },
        sender: {
          id: 'sender-1',
          firstName: 'Sender',
          name: null,
          description: null,
          identityStatus: UserIdentityStatus.VERIFIED,
          photoContentType: null,
          deletedAt: null,
        },
        deliveryCode: null,
      };
      const prisma = {
        $queryRaw: vi.fn().mockResolvedValue([]),
        $transaction: vi.fn().mockResolvedValue([1, [booking]]),
        booking: {
          count: vi.fn().mockResolvedValue(1),
          findMany: vi.fn().mockResolvedValue([booking]),
        },
      } as unknown as PrismaService;
      const expiration = {
        expireSentBookingsIfDue: vi.fn().mockResolvedValue(undefined),
      } as unknown as BookingExpirationService;
      const service = new BookingsService(
        prisma,
        expiration,
        {} as MessagesService,
        pushNotifications,
        new ConfigService(),
      );

      const result = await service.findSent('sender-1', { page: 1, limit: 10 });

      expect(result.data[0].sender).toMatchObject({
        id: 'sender-1',
        rating: null,
        reviewCount: 0,
      });
      expect(result.data[0].trip.traveler).toMatchObject({
        id: 'traveler-1',
        firstName: 'Traveler',
        identityVerified: true,
        profilePhotoAvailable: false,
        rating: null,
        reviewCount: 0,
      });
      expect(result.data[0].trip.traveler).not.toHaveProperty('email');
    });
  });
  const service = new BookingsService(
    prisma,
    expiration,
    messages,
    pushNotifications,
    config,
  );

  function input(
    overrides: Partial<{
      grams: number;
      luggageOptionId: string;
      items: Array<{
        description: string;
        category: ParcelCategory;
        declaredValueCents: number;
      }>;
      recipient: { name: string; email?: string; phone?: string };
    }> = {},
  ) {
    return {
      tripId: '4c16d7df-c181-4f36-96f3-76a42cebe08a',
      luggageOptionId: '36bc7db8-fcb7-42f9-97e0-e9ca42386123',
      grams: 2_500,
      items: [
        {
          description: 'Books',
          category: ParcelCategory.BOOKS,
          declaredValueCents: 5_000,
        },
      ],
      recipient: { name: 'Recipient', email: 'recipient@example.com' },
      ...overrides,
    };
  }

  beforeEach(() => transaction.mockReset());

  it('rejects non-positive or fractional weight before opening a transaction', async () => {
    await expect(
      service.request(
        '517e34d6-b130-4155-8994-d3bd05350fb3',
        input({ grams: 0 }),
      ),
    ).rejects.toBeInstanceOf(BadRequestException);
    await expect(
      service.request(
        '517e34d6-b130-4155-8994-d3bd05350fb3',
        input({ grams: 1.5 }),
      ),
    ).rejects.toBeInstanceOf(BadRequestException);
    expect(transaction).not.toHaveBeenCalled();
  });

  it('rejects declared item values whose sum exceeds 300 euros', async () => {
    await expect(
      service.request(
        '517e34d6-b130-4155-8994-d3bd05350fb3',
        input({
          items: [
            {
              description: 'Books',
              category: ParcelCategory.BOOKS,
              declaredValueCents: 15_001,
            },
            {
              description: 'Other',
              category: ParcelCategory.OTHER,
              declaredValueCents: 15_000,
            },
          ],
        }),
      ),
    ).rejects.toBeInstanceOf(BadRequestException);
    expect(transaction).not.toHaveBeenCalled();
  });

  it('requires a recipient e-mail and rejects always-prohibited categories', async () => {
    await expect(
      service.request(
        '517e34d6-b130-4155-8994-d3bd05350fb3',
        input({ recipient: { name: 'Recipient' } }),
      ),
    ).rejects.toBeInstanceOf(BadRequestException);
    await expect(
      service.request(
        '517e34d6-b130-4155-8994-d3bd05350fb3',
        input({
          items: [
            {
              description: 'Cash',
              category: ParcelCategory.CASH,
              declaredValueCents: 0,
            },
          ],
        }),
      ),
    ).rejects.toBeInstanceOf(BadRequestException);
    expect(transaction).not.toHaveBeenCalled();
  });
});
