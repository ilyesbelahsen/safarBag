import { BadRequestException } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { describe, expect, it, vi } from 'vitest';
import { PushNotificationsService } from '../notifications/push-notifications.service.js';
import { PrismaService } from '../prisma/prisma.service.js';
import { SendMessageDto } from './dto/send-message.dto.js';
import { MESSAGE_CONTACT_INFO_BLOCKED_CODE } from './message-contact-filter.js';
import { MessagesService } from './messages.service.js';

describe('MessagesService contact information validation', () => {
  it('rejects a conversation message before opening a write transaction', async () => {
    const transaction = vi.fn();
    const service = new MessagesService(
      { $transaction: transaction } as unknown as PrismaService,
      {} as PushNotificationsService,
    );
    const input = Object.assign(new SendMessageDto(), {
      content: 'alice@example.com',
    });

    await expect(
      service.send('conversation-id', 'user-id', input),
    ).rejects.toBeInstanceOf(BadRequestException);
    expect(transaction).not.toHaveBeenCalled();
  });

  it('rejects the initial booking message before touching its transaction', async () => {
    const transaction = {} as Prisma.TransactionClient;
    const service = new MessagesService(
      {} as PrismaService,
      {} as PushNotificationsService,
    );

    try {
      await service.createBookingRequestMessage(
        transaction,
        'conversation-id',
        'user-id',
        'traveler-id',
        'Call me at +33 6 12 34 56 78.',
      );
      throw new Error('Expected contact information to be rejected.');
    } catch (error) {
      expect(error).toBeInstanceOf(BadRequestException);
      expect((error as BadRequestException).getResponse()).toMatchObject({
        code: MESSAGE_CONTACT_INFO_BLOCKED_CODE,
      });
    }
  });
});
