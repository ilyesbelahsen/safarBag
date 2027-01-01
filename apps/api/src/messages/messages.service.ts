import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  HttpException,
  HttpStatus,
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import { PushNotificationsService } from '../notifications/push-notifications.service.js';
import { getPublicReviewSummaries } from '../reviews/review-statistics.js';
import { CreateMessageReportDto } from './dto/create-message-report.dto.js';
import { ListConversationsDto } from './dto/list-conversations.dto.js';
import { ListMessagesDto } from './dto/list-messages.dto.js';
import { SendMessageDto } from './dto/send-message.dto.js';
import { assertMessageContainsNoContactInfo } from './message-contact-filter.js';

const NEW_CONVERSATIONS_PER_HOUR = 10;
const MESSAGES_PER_MINUTE = 10;
const HOUR_MS = 60 * 60 * 1_000;
const MINUTE_MS = 60 * 1_000;

type ConversationRow = {
  conversationId: string;
  tripId: string;
  bookingId: string | null;
  bookingStatus: string | null;
  createdAt: Date;
  originCity: string;
  destinationCity: string;
  originCityId: number | null;
  destinationCityId: number | null;
  otherUserId: string;
  otherUserFirstName: string | null;
  otherUserIdentityVerified: boolean;
  otherUserProfilePhotoAvailable: boolean;
  departureAt: Date;
  lastMessageId: string | null;
  lastMessageContent: string | null;
  lastMessageAt: Date | null;
  lastMessageIsMine: boolean | null;
  unreadCount: number;
  isBlocked: boolean;
};

@Injectable()
export class MessagesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly pushNotifications: PushNotificationsService,
  ) {}

  async openTripConversation(userId: string, tripId: string) {
    return this.prisma.$transaction(async (transaction) => {
      await this.lockActiveUser(transaction, userId);

      const existing = await transaction.conversation.findUnique({
        where: { tripId_senderId: { tripId, senderId: userId } },
        select: { id: true, tripId: true, travelerId: true },
      });
      if (existing) {
        await this.requireNotBlocked(transaction, userId, existing.travelerId);
        return this.getConversationSummary(transaction, existing.id, userId);
      }

      const trip = await transaction.trip.findUnique({
        where: { id: tripId },
        select: {
          id: true,
          travelerId: true,
          status: true,
          departureAt: true,
        },
      });
      if (!trip || trip.status !== 'PUBLISHED') {
        throw new NotFoundException('Trip not found.');
      }
      if (trip.travelerId === userId) {
        throw new BadRequestException('You cannot contact yourself.');
      }

      await this.requireNotBlocked(transaction, userId, trip.travelerId);
      const conversation = await this.getOrCreateForBooking(
        transaction,
        trip.id,
        userId,
        trip.travelerId,
      );
      return this.getConversationSummary(transaction, conversation.id, userId);
    });
  }

  async getOrCreateForBooking(
    transaction: Prisma.TransactionClient,
    tripId: string,
    senderId: string,
    travelerId: string,
  ) {
    await this.lockUserAction(transaction, senderId, 'new-conversation');
    const existing = await transaction.conversation.findUnique({
      where: { tripId_senderId: { tripId, senderId } },
      select: { id: true },
    });
    if (existing) return existing;

    const createdSince = new Date(Date.now() - HOUR_MS);
    const recentConversations = await transaction.conversation.count({
      where: { senderId, createdAt: { gte: createdSince } },
    });
    if (recentConversations >= NEW_CONVERSATIONS_PER_HOUR) {
      throw new HttpException(
        'The conversation creation limit has been reached.',
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }

    return transaction.conversation.create({
      data: { tripId, senderId, travelerId },
      select: { id: true },
    });
  }

  async createBookingRequestMessage(
    transaction: Prisma.TransactionClient,
    conversationId: string,
    senderId: string,
    travelerId: string,
    content: string,
  ) {
    const normalizedContent = content.trim();
    if (!normalizedContent) {
      throw new BadRequestException('Message content cannot be empty.');
    }
    assertMessageContainsNoContactInfo(normalizedContent);

    const conversation = await this.requireParticipantInTransaction(
      transaction,
      conversationId,
      senderId,
    );
    if (
      conversation.senderId !== senderId ||
      conversation.travelerId !== travelerId
    ) {
      throw new ForbiddenException('The booking conversation is unavailable.');
    }
    await this.requireNotBlocked(transaction, senderId, travelerId);
    await this.assertCanSendMessage(transaction, senderId);

    return transaction.message.create({
      data: {
        conversationId,
        authorId: senderId,
        content: normalizedContent,
      },
      select: { id: true, content: true, createdAt: true },
    });
  }

  async listConversations(userId: string, pagination: ListConversationsDto) {
    await this.lockActiveUserOutsideTransaction(userId);
    const skip = (pagination.page - 1) * pagination.limit;
    const where: Prisma.ConversationWhereInput = {
      OR: [{ senderId: userId }, { travelerId: userId }],
    };
    const [total, rows] = await Promise.all([
      this.prisma.conversation.count({ where }),
      this.prisma.$queryRaw<ConversationRow[]>`
        SELECT
          CASE
            WHEN conversation.sender_id = ${userId}::uuid
              THEN traveler.id
            ELSE sender.id
          END AS "otherUserId",
          CASE
            WHEN conversation.sender_id = ${userId}::uuid
              THEN CASE WHEN traveler.deleted_at IS NULL
                THEN traveler.first_name ELSE NULL END
            ELSE CASE WHEN sender.deleted_at IS NULL
              THEN sender.first_name ELSE NULL END
          END AS "otherUserFirstName",
          CASE
            WHEN conversation.sender_id = ${userId}::uuid
              THEN traveler.deleted_at IS NULL
                AND traveler.identity_status = 'VERIFIED'
            ELSE sender.deleted_at IS NULL
              AND sender.identity_status = 'VERIFIED'
          END AS "otherUserIdentityVerified",
          CASE
            WHEN conversation.sender_id = ${userId}::uuid
              THEN traveler.deleted_at IS NULL
                AND traveler.photo_content_type IS NOT NULL
            ELSE sender.deleted_at IS NULL
              AND sender.photo_content_type IS NOT NULL
          END AS "otherUserProfilePhotoAvailable",
          conversation.id AS "conversationId",
          conversation.trip_id AS "tripId",
          latest_booking.id AS "bookingId",
          latest_booking.status AS "bookingStatus",
          conversation.created_at AS "createdAt",
          trip.origin_city AS "originCity",
          trip.destination_city AS "destinationCity",
          trip.origin_city_id AS "originCityId",
          trip.destination_city_id AS "destinationCityId",
          trip.departure_at AS "departureAt",
          latest.id AS "lastMessageId",
          latest.content AS "lastMessageContent",
          latest.created_at AS "lastMessageAt",
          latest.author_id = ${userId}::uuid AS "lastMessageIsMine",
          unread.count AS "unreadCount",
          EXISTS (
            SELECT 1 FROM user_blocks AS block
            WHERE (block.blocker_id = conversation.sender_id
                   AND block.blocked_id = conversation.traveler_id)
               OR (block.blocker_id = conversation.traveler_id
                   AND block.blocked_id = conversation.sender_id)
          ) AS "isBlocked"
        FROM conversations AS conversation
        INNER JOIN trips AS trip ON trip.id = conversation.trip_id
        INNER JOIN users AS sender ON sender.id = conversation.sender_id
        INNER JOIN users AS traveler ON traveler.id = conversation.traveler_id
        LEFT JOIN LATERAL (
          SELECT booking.id, booking.status
          FROM bookings AS booking
          WHERE booking.conversation_id = conversation.id
          ORDER BY booking.created_at DESC, booking.id DESC
          LIMIT 1
        ) AS latest_booking ON TRUE
        LEFT JOIN LATERAL (
          SELECT message.id, message.content, message.created_at, message.author_id
          FROM messages AS message
          WHERE message.conversation_id = conversation.id
          ORDER BY message.created_at DESC, message.id DESC
          LIMIT 1
        ) AS latest ON TRUE
        LEFT JOIN LATERAL (
          SELECT COUNT(*)::int AS count
          FROM messages AS message
          WHERE message.conversation_id = conversation.id
            AND message.author_id <> ${userId}::uuid
            AND message.read_at IS NULL
        ) AS unread ON TRUE
        WHERE conversation.sender_id = ${userId}::uuid
           OR conversation.traveler_id = ${userId}::uuid
        ORDER BY COALESCE(latest.created_at, conversation.created_at) DESC,
                 conversation.id DESC
        LIMIT ${pagination.limit}
        OFFSET ${skip}
      `,
    ]);
    const reviewSummaries = await getPublicReviewSummaries(
      this.prisma,
      rows.map((row) => row.otherUserId),
    );

    return {
      data: rows.map((row) => ({
        conversationId: row.conversationId,
        tripId: row.tripId,
        bookingId: row.bookingId,
        bookingStatus: row.bookingStatus,
        originCity: row.originCity,
        destinationCity: row.destinationCity,
        originCityId: row.originCityId,
        destinationCityId: row.destinationCityId,
        departureAt: row.departureAt,
        otherTraveler: {
          id: row.otherUserId,
          firstName: row.otherUserFirstName,
          identityVerified: row.otherUserIdentityVerified,
          profilePhotoAvailable: row.otherUserProfilePhotoAvailable,
          rating: reviewSummaries.get(row.otherUserId)?.rating ?? null,
          reviewCount: reviewSummaries.get(row.otherUserId)?.reviewCount ?? 0,
        },
        lastActivityAt: row.lastMessageAt ?? row.createdAt,
        lastMessage: row.lastMessageId
          ? {
              content: row.lastMessageContent,
              createdAt: row.lastMessageAt,
              isMine: row.lastMessageIsMine === true,
            }
          : null,
        unreadCount: row.unreadCount,
        isBlocked: row.isBlocked,
      })),
      pagination: {
        page: pagination.page,
        limit: pagination.limit,
        total,
        totalPages: Math.ceil(total / pagination.limit),
      },
    };
  }

  async unreadCount(userId: string): Promise<number> {
    await this.lockActiveUserOutsideTransaction(userId);
    return this.prisma.message.count({
      where: {
        authorId: { not: userId },
        readAt: null,
        conversation: {
          OR: [{ senderId: userId }, { travelerId: userId }],
        },
      },
    });
  }

  async listMessages(
    conversationId: string,
    userId: string,
    pagination: ListMessagesDto,
  ) {
    await this.requireParticipant(conversationId, userId);

    let cursorCondition: Prisma.MessageWhereInput = {};
    if (pagination.beforeId) {
      const cursor = await this.prisma.message.findFirst({
        where: { id: pagination.beforeId, conversationId },
        select: { id: true, createdAt: true },
      });
      if (!cursor) {
        throw new BadRequestException('The message cursor is invalid.');
      }
      cursorCondition = {
        OR: [
          { createdAt: { lt: cursor.createdAt } },
          { createdAt: cursor.createdAt, id: { lt: cursor.id } },
        ],
      };
    }

    const page = await this.prisma.message.findMany({
      where: { conversationId, ...cursorCondition },
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
      take: pagination.limit + 1,
      select: {
        id: true,
        authorId: true,
        content: true,
        createdAt: true,
      },
    });
    const hasMore = page.length > pagination.limit;
    const messages = page.slice(0, pagination.limit).reverse();
    if (messages.length > 0) {
      await this.prisma.message.updateMany({
        where: {
          id: { in: messages.map((message) => message.id) },
          authorId: { not: userId },
          readAt: null,
        },
        data: { readAt: new Date() },
      });
    }

    const summary = await this.getConversationSummary(
      this.prisma,
      conversationId,
      userId,
    );
    return {
      conversation: summary,
      data: messages.map((message) => ({
        id: message.id,
        content: message.content,
        createdAt: message.createdAt,
        isMine: message.authorId === userId,
      })),
      pagination: {
        limit: pagination.limit,
        hasMore,
        nextCursor: hasMore ? (messages[0]?.id ?? null) : null,
      },
    };
  }

  async send(conversationId: string, userId: string, input: SendMessageDto) {
    const content = input.content.trim();
    if (!content) {
      throw new BadRequestException('Message content cannot be empty.');
    }
    assertMessageContainsNoContactInfo(content);
    const message = await this.prisma.$transaction(async (transaction) => {
      await this.lockActiveUser(transaction, userId);
      const conversation = await this.requireParticipantInTransaction(
        transaction,
        conversationId,
        userId,
      );
      await this.requireNotBlocked(
        transaction,
        userId,
        conversation.senderId === userId
          ? conversation.travelerId
          : conversation.senderId,
      );
      await this.assertCanSendMessage(transaction, userId);
      const message = await transaction.message.create({
        data: { conversationId, authorId: userId, content },
        select: { id: true, content: true, createdAt: true },
      });
      const recipientId =
        conversation.senderId === userId
          ? conversation.travelerId
          : conversation.senderId;
      await this.pushNotifications.enqueue(transaction, {
        recipientId,
        type: 'MESSAGE_RECEIVED',
        tripId: conversation.tripId,
        conversationId,
      });
      return message;
    });
    return {
      id: message.id,
      content: message.content,
      createdAt: message.createdAt,
      isMine: true,
    };
  }

  async report(
    conversationId: string,
    reporterId: string,
    input: CreateMessageReportDto,
  ) {
    try {
      return await this.prisma.$transaction(async (transaction) => {
        await this.lockActiveUser(transaction, reporterId);
        await this.requireParticipantInTransaction(
          transaction,
          conversationId,
          reporterId,
        );

        if (input.messageId) {
          const target = await transaction.message.findFirst({
            where: { id: input.messageId, conversationId },
            select: { authorId: true },
          });
          if (!target) {
            throw new NotFoundException('The reported message was not found.');
          }
          if (target.authorId === reporterId) {
            throw new BadRequestException(
              'You cannot report your own message.',
            );
          }
        }

        const messageId = input.messageId ?? null;
        const existing = await transaction.messageReport.findFirst({
          where: { conversationId, reporterId, messageId },
          select: { id: true },
        });
        if (existing) {
          throw new ConflictException('This target has already been reported.');
        }

        return transaction.messageReport.create({
          data: {
            conversationId,
            messageId,
            reporterId,
            reason: input.reason,
            comment: input.comment?.trim() || null,
          },
          select: {
            id: true,
            conversationId: true,
            messageId: true,
            createdAt: true,
          },
        });
      });
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2002'
      ) {
        throw new ConflictException('This target has already been reported.');
      }
      throw error;
    }
  }

  async block(conversationId: string, blockerId: string) {
    const conversation = await this.requireParticipant(
      conversationId,
      blockerId,
    );
    const blockedId =
      conversation.senderId === blockerId
        ? conversation.travelerId
        : conversation.senderId;
    await this.prisma.userBlock.upsert({
      where: { blockerId_blockedId: { blockerId, blockedId } },
      create: { blockerId, blockedId },
      update: {},
    });
    return { blocked: true };
  }

  async listBookingMessages(
    bookingId: string,
    userId: string,
    pagination: ListMessagesDto,
  ) {
    const conversationId = await this.conversationForBooking(bookingId, userId);
    return this.listMessages(conversationId, userId, pagination);
  }

  async sendBookingMessage(
    bookingId: string,
    userId: string,
    input: SendMessageDto,
  ) {
    const conversationId = await this.conversationForBooking(bookingId, userId);
    return this.send(conversationId, userId, input);
  }

  async reportBookingMessage(
    bookingId: string,
    reporterId: string,
    input: CreateMessageReportDto,
  ) {
    const conversationId = await this.conversationForBooking(
      bookingId,
      reporterId,
    );
    return this.report(conversationId, reporterId, input);
  }

  private async conversationForBooking(bookingId: string, userId: string) {
    const booking = await this.prisma.booking.findUnique({
      where: { id: bookingId },
      select: {
        conversationId: true,
        senderId: true,
        trip: { select: { travelerId: true } },
      },
    });
    if (
      !booking ||
      (booking.senderId !== userId && booking.trip.travelerId !== userId)
    ) {
      throw new NotFoundException('Conversation not found.');
    }
    return booking.conversationId;
  }

  private async requireParticipant(conversationId: string, userId: string) {
    const conversation = await this.prisma.conversation.findUnique({
      where: { id: conversationId },
      select: {
        id: true,
        tripId: true,
        senderId: true,
        travelerId: true,
        sender: { select: { deletedAt: true } },
        traveler: { select: { deletedAt: true } },
      },
    });
    if (
      !conversation ||
      (conversation.senderId !== userId &&
        conversation.travelerId !== userId) ||
      conversation.sender.deletedAt ||
      conversation.traveler.deletedAt
    ) {
      throw new NotFoundException('Conversation not found.');
    }
    return conversation;
  }

  private async requireParticipantInTransaction(
    transaction: Prisma.TransactionClient,
    conversationId: string,
    userId: string,
  ) {
    const conversation = await transaction.conversation.findUnique({
      where: { id: conversationId },
      select: { tripId: true, senderId: true, travelerId: true },
    });
    if (
      !conversation ||
      (conversation.senderId !== userId && conversation.travelerId !== userId)
    ) {
      throw new NotFoundException('Conversation not found.');
    }
    return conversation;
  }

  private async requireNotBlocked(
    transaction: Prisma.TransactionClient,
    userId: string,
    otherUserId: string,
  ) {
    const block = await transaction.userBlock.findFirst({
      where: {
        OR: [
          { blockerId: userId, blockedId: otherUserId },
          { blockerId: otherUserId, blockedId: userId },
        ],
      },
      select: { blockerId: true },
    });
    if (block) {
      throw new ForbiddenException('Messaging is unavailable.');
    }
  }

  private async assertCanSendMessage(
    transaction: Prisma.TransactionClient,
    userId: string,
  ) {
    await this.lockUserAction(transaction, userId, 'send-message');
    const sentSince = new Date(Date.now() - MINUTE_MS);
    const recentMessages = await transaction.message.count({
      where: { authorId: userId, createdAt: { gte: sentSince } },
    });
    if (recentMessages >= MESSAGES_PER_MINUTE) {
      throw new HttpException(
        'The message sending limit has been reached.',
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }
  }

  private async getConversationSummary(
    client: Prisma.TransactionClient | PrismaService,
    conversationId: string,
    userId: string,
  ) {
    const conversation = await client.conversation.findUnique({
      where: { id: conversationId },
      select: {
        id: true,
        tripId: true,
        senderId: true,
        travelerId: true,
        createdAt: true,
        sender: {
          select: {
            id: true,
            firstName: true,
            identityStatus: true,
            photoContentType: true,
            deletedAt: true,
          },
        },
        traveler: {
          select: {
            id: true,
            firstName: true,
            identityStatus: true,
            photoContentType: true,
            deletedAt: true,
          },
        },
        trip: {
          select: {
            status: true,
            originCity: true,
            destinationCity: true,
            originCityId: true,
            destinationCityId: true,
            departureAt: true,
            departureLocalAt: true,
            arrivalLocalAt: true,
          },
        },
        bookings: {
          orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
          take: 1,
          select: { id: true, status: true },
        },
      },
    });
    if (
      !conversation ||
      (conversation.senderId !== userId && conversation.travelerId !== userId)
    ) {
      throw new NotFoundException('Conversation not found.');
    }
    const otherUserId =
      conversation.senderId === userId
        ? conversation.travelerId
        : conversation.senderId;
    const otherUser =
      conversation.senderId === userId
        ? conversation.traveler
        : conversation.sender;
    const blocked = await client.userBlock.findFirst({
      where: {
        OR: [
          { blockerId: userId, blockedId: otherUserId },
          { blockerId: otherUserId, blockedId: userId },
        ],
      },
      select: { blockerId: true },
    });
    const booking = conversation.bookings[0];
    const reviewSummary = (
      await getPublicReviewSummaries(this.prisma, [otherUserId])
    ).get(otherUserId);
    const activeOtherUser = otherUser.deletedAt === null;
    return {
      conversationId: conversation.id,
      tripId: conversation.tripId,
      tripStatus: conversation.trip.status,
      bookingId: booking?.id ?? null,
      bookingStatus: booking?.status ?? null,
      originCity: conversation.trip.originCity,
      destinationCity: conversation.trip.destinationCity,
      originCityId: conversation.trip.originCityId,
      destinationCityId: conversation.trip.destinationCityId,
      departureAt: conversation.trip.departureAt,
      departureLocalAt: conversation.trip.departureLocalAt,
      arrivalLocalAt: conversation.trip.arrivalLocalAt,
      createdAt: conversation.createdAt,
      isBlocked: blocked !== null,
      otherTraveler: {
        id: otherUser.id,
        firstName: activeOtherUser ? otherUser.firstName : null,
        identityVerified:
          activeOtherUser && otherUser.identityStatus === 'VERIFIED',
        profilePhotoAvailable:
          activeOtherUser && otherUser.photoContentType !== null,
        rating: reviewSummary?.rating ?? null,
        reviewCount: reviewSummary?.reviewCount ?? 0,
      },
    };
  }

  private async lockActiveUser(
    transaction: Prisma.TransactionClient,
    userId: string,
  ): Promise<void> {
    const activeUser = await transaction.$queryRaw<Array<{ id: string }>>`
      SELECT id FROM users
      WHERE id = ${userId}::uuid
        AND deleted_at IS NULL AND suspended_at IS NULL
      FOR SHARE
    `;
    if (activeUser.length !== 1) {
      throw new UnauthorizedException(
        'The authenticated account is unavailable.',
      );
    }
  }

  private async lockActiveUserOutsideTransaction(userId: string) {
    const activeUser = await this.prisma.user.findFirst({
      where: { id: userId, deletedAt: null, suspendedAt: null },
      select: { id: true },
    });
    if (!activeUser) {
      throw new UnauthorizedException(
        'The authenticated account is unavailable.',
      );
    }
  }

  private async lockUserAction(
    transaction: Prisma.TransactionClient,
    userId: string,
    action: string,
  ) {
    await transaction.$queryRaw<Array<{ locked: boolean }>>`
      SELECT EXISTS (
        SELECT pg_advisory_xact_lock(
          hashtext(${userId}),
          hashtext(${action})
        )
      ) AS locked
    `;
  }
}
