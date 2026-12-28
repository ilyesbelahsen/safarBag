import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service.js';
import { CreateMessageReportDto } from './dto/create-message-report.dto.js';
import { ListConversationsDto } from './dto/list-conversations.dto.js';
import { ListMessagesDto } from './dto/list-messages.dto.js';
import { SendMessageDto } from './dto/send-message.dto.js';

type ConversationRow = {
  bookingId: string;
  bookingStatus: string;
  bookingCreatedAt: Date;
  originCity: string;
  destinationCity: string;
  departureAt: Date;
  lastMessageId: string | null;
  lastMessageContent: string | null;
  lastMessageAt: Date | null;
  lastMessageIsMine: boolean | null;
  unreadCount: number;
};

@Injectable()
export class MessagesService {
  constructor(private readonly prisma: PrismaService) {}

  async listConversations(userId: string, pagination: ListConversationsDto) {
    const skip = (pagination.page - 1) * pagination.limit;
    const where: Prisma.BookingWhereInput = {
      OR: [{ senderId: userId }, { trip: { travelerId: userId } }],
    };
    const [total, rows] = await Promise.all([
      this.prisma.booking.count({ where }),
      this.prisma.$queryRaw<ConversationRow[]>`
        SELECT
          booking.id AS "bookingId",
          booking.status AS "bookingStatus",
          booking.created_at AS "bookingCreatedAt",
          trip.origin_city AS "originCity",
          trip.destination_city AS "destinationCity",
          trip.departure_at AS "departureAt",
          latest.id AS "lastMessageId",
          latest.content AS "lastMessageContent",
          latest.created_at AS "lastMessageAt",
          latest.author_id = ${userId}::uuid AS "lastMessageIsMine",
          unread.count AS "unreadCount"
        FROM bookings AS booking
        INNER JOIN trips AS trip ON trip.id = booking.trip_id
        LEFT JOIN LATERAL (
          SELECT message.id, message.content, message.created_at, message.author_id
          FROM messages AS message
          WHERE message.booking_id = booking.id
          ORDER BY message.created_at DESC, message.id DESC
          LIMIT 1
        ) AS latest ON TRUE
        LEFT JOIN LATERAL (
          SELECT COUNT(*)::int AS count
          FROM messages AS message
          WHERE message.booking_id = booking.id
            AND message.author_id <> ${userId}::uuid
            AND message.read_at IS NULL
        ) AS unread ON TRUE
        WHERE booking.sender_id = ${userId}::uuid
          OR trip.traveler_id = ${userId}::uuid
        ORDER BY COALESCE(latest.created_at, booking.created_at) DESC, booking.id DESC
        LIMIT ${pagination.limit}
        OFFSET ${skip}
      `,
    ]);

    return {
      data: rows.map((row) => ({
        bookingId: row.bookingId,
        bookingStatus: row.bookingStatus,
        originCity: row.originCity,
        destinationCity: row.destinationCity,
        departureAt: row.departureAt,
        lastActivityAt: row.lastMessageAt ?? row.bookingCreatedAt,
        lastMessage: row.lastMessageId
          ? {
              content: row.lastMessageContent,
              createdAt: row.lastMessageAt,
              isMine: row.lastMessageIsMine === true,
            }
          : null,
        unreadCount: row.unreadCount,
      })),
      pagination: {
        page: pagination.page,
        limit: pagination.limit,
        total,
        totalPages: Math.ceil(total / pagination.limit),
      },
    };
  }

  async listMessages(
    bookingId: string,
    userId: string,
    pagination: ListMessagesDto,
  ) {
    const booking = await this.requireParticipant(bookingId, userId);

    let cursorCondition: Prisma.MessageWhereInput = {};
    if (pagination.beforeId) {
      const cursor = await this.prisma.message.findFirst({
        where: { id: pagination.beforeId, bookingId },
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
      where: { bookingId, ...cursorCondition },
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

    return {
      conversation: {
        bookingId,
        bookingStatus: booking.status,
        originCity: booking.trip.originCity,
        destinationCity: booking.trip.destinationCity,
        departureAt: booking.trip.departureAt,
      },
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

  async send(bookingId: string, userId: string, input: SendMessageDto) {
    const content = input.content.trim();
    if (!content) {
      throw new BadRequestException('Message content cannot be empty.');
    }
    const message = await this.prisma.$transaction(async (transaction) => {
      await this.lockActiveUser(transaction, userId);
      await this.requireParticipantInTransaction(
        transaction,
        bookingId,
        userId,
      );
      return transaction.message.create({
        data: { bookingId, authorId: userId, content },
        select: { id: true, content: true, createdAt: true },
      });
    });
    return {
      id: message.id,
      content: message.content,
      createdAt: message.createdAt,
      isMine: true,
    };
  }

  async report(
    bookingId: string,
    reporterId: string,
    input: CreateMessageReportDto,
  ) {
    try {
      return await this.prisma.$transaction(async (transaction) => {
        await this.lockActiveUser(transaction, reporterId);
        await this.requireParticipantInTransaction(
          transaction,
          bookingId,
          reporterId,
        );

        if (input.messageId) {
          const target = await transaction.message.findFirst({
            where: { id: input.messageId, bookingId },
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
          where: { bookingId, reporterId, messageId },
          select: { id: true },
        });
        if (existing) {
          throw new ConflictException(
            'This target has already been reported.',
          );
        }

        return transaction.messageReport.create({
          data: {
            bookingId,
            messageId,
            reporterId,
            reason: input.reason,
            comment: input.comment?.trim() || null,
          },
          select: {
            id: true,
            bookingId: true,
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

  private async requireParticipant(bookingId: string, userId: string) {
    const booking = await this.prisma.booking.findUnique({
      where: { id: bookingId },
      select: {
        senderId: true,
        status: true,
        trip: {
          select: {
            travelerId: true,
            originCity: true,
            destinationCity: true,
            departureAt: true,
          },
        },
      },
    });
    if (
      !booking ||
      (booking.senderId !== userId && booking.trip.travelerId !== userId)
    ) {
      throw new NotFoundException('Conversation not found.');
    }
    return booking;
  }

  private async lockActiveUser(
    transaction: Prisma.TransactionClient,
    userId: string,
  ): Promise<void> {
    const activeUser = await transaction.$queryRaw<Array<{ id: string }>>`
      SELECT id FROM users
      WHERE id = ${userId}::uuid AND deleted_at IS NULL
      FOR SHARE
    `;
    if (activeUser.length !== 1) {
      throw new UnauthorizedException(
        'The authenticated account is unavailable.',
      );
    }
  }

  private async requireParticipantInTransaction(
    transaction: Prisma.TransactionClient,
    bookingId: string,
    userId: string,
  ): Promise<void> {
    const booking = await transaction.booking.findUnique({
      where: { id: bookingId },
      select: {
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
  }
}
