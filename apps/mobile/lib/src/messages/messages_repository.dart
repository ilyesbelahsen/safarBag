import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_failure.dart';
import '../core/providers.dart';

enum MessageReportReason {
  scamOrOffPlatformPayment('SCAM_OR_OFF_PLATFORM_PAYMENT'),
  prohibitedItem('PROHIBITED_ITEM'),
  insultsOrHarassment('INSULTS_OR_HARASSMENT'),
  other('OTHER');

  const MessageReportReason(this.apiValue);

  final String apiValue;
}

class MessagePreview {
  const MessagePreview({
    required this.content,
    required this.createdAt,
    required this.isMine,
  });

  final String content;
  final DateTime createdAt;
  final bool isMine;

  factory MessagePreview.fromJson(Map<String, dynamic> json) {
    final content = json['content'];
    final createdAt = json['createdAt'];
    final isMine = json['isMine'];
    if (content is! String || createdAt is! String || isMine is! bool) {
      throw const FormatException(
        'The server returned an invalid message preview.',
      );
    }
    return MessagePreview(
      content: content,
      createdAt: DateTime.parse(createdAt),
      isMine: isMine,
    );
  }
}

class MessageConversation {
  const MessageConversation({
    required this.bookingId,
    required this.bookingStatus,
    required this.originCity,
    required this.destinationCity,
    required this.departureAt,
    required this.lastActivityAt,
    required this.unreadCount,
    this.lastMessage,
  });

  final String bookingId;
  final String bookingStatus;
  final String originCity;
  final String destinationCity;
  final DateTime departureAt;
  final DateTime lastActivityAt;
  final int unreadCount;
  final MessagePreview? lastMessage;

  factory MessageConversation.fromJson(Map<String, dynamic> json) {
    final bookingId = json['bookingId'];
    final bookingStatus = json['bookingStatus'];
    final originCity = json['originCity'];
    final destinationCity = json['destinationCity'];
    final departureAt = json['departureAt'];
    final lastActivityAt = json['lastActivityAt'];
    final unreadCount = json['unreadCount'];
    final lastMessage = json['lastMessage'];
    if (bookingId is! String ||
        bookingStatus is! String ||
        originCity is! String ||
        destinationCity is! String ||
        departureAt is! String ||
        lastActivityAt is! String ||
        unreadCount is! int ||
        (lastMessage != null && lastMessage is! Map<String, dynamic>)) {
      throw const FormatException(
        'The server returned an invalid conversation.',
      );
    }
    return MessageConversation(
      bookingId: bookingId,
      bookingStatus: bookingStatus,
      originCity: originCity,
      destinationCity: destinationCity,
      departureAt: DateTime.parse(departureAt),
      lastActivityAt: DateTime.parse(lastActivityAt),
      unreadCount: unreadCount,
      lastMessage: lastMessage == null
          ? null
          : MessagePreview.fromJson(lastMessage as Map<String, dynamic>),
    );
  }
}

class MessageConversationsPage {
  const MessageConversationsPage({
    required this.conversations,
    required this.page,
    required this.totalPages,
  });

  final List<MessageConversation> conversations;
  final int page;
  final int totalPages;

  bool get hasMore => page < totalPages;

  factory MessageConversationsPage.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final pagination = json['pagination'];
    if (data is! List<dynamic> || pagination is! Map<String, dynamic>) {
      throw const FormatException('The server returned invalid conversations.');
    }
    final page = pagination['page'];
    final totalPages = pagination['totalPages'];
    if (page is! int || totalPages is! int) {
      throw const FormatException(
        'The server returned invalid conversation pagination.',
      );
    }
    return MessageConversationsPage(
      conversations: data
          .map(
            (item) =>
                MessageConversation.fromJson(item as Map<String, dynamic>),
          )
          .toList(growable: false),
      page: page,
      totalPages: totalPages,
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.content,
    required this.createdAt,
    required this.isMine,
  });

  final String id;
  final String content;
  final DateTime createdAt;
  final bool isMine;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final content = json['content'];
    final createdAt = json['createdAt'];
    final isMine = json['isMine'];
    if (id is! String ||
        content is! String ||
        createdAt is! String ||
        isMine is! bool) {
      throw const FormatException('The server returned an invalid message.');
    }
    return ChatMessage(
      id: id,
      content: content,
      createdAt: DateTime.parse(createdAt),
      isMine: isMine,
    );
  }
}

class ChatMessagePage {
  const ChatMessagePage({
    required this.messages,
    required this.hasMore,
    required this.nextCursor,
    this.conversation,
  });

  final List<ChatMessage> messages;
  final bool hasMore;
  final String? nextCursor;
  final MessageConversationSummary? conversation;

  factory ChatMessagePage.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final pagination = json['pagination'];
    final conversation = json['conversation'];
    if (data is! List<dynamic> ||
        pagination is! Map<String, dynamic> ||
        conversation is! Map<String, dynamic>) {
      throw const FormatException('The server returned invalid messages.');
    }
    final hasMore = pagination['hasMore'];
    final nextCursor = pagination['nextCursor'];
    if (hasMore is! bool || (nextCursor != null && nextCursor is! String)) {
      throw const FormatException('The server returned invalid pagination.');
    }
    return ChatMessagePage(
      messages: data
          .map((item) => ChatMessage.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      hasMore: hasMore,
      nextCursor: nextCursor as String?,
      conversation: MessageConversationSummary.fromJson(conversation),
    );
  }
}

class MessageConversationSummary {
  const MessageConversationSummary({
    required this.bookingId,
    required this.bookingStatus,
    required this.originCity,
    required this.destinationCity,
    required this.departureAt,
  });

  final String bookingId;
  final String bookingStatus;
  final String originCity;
  final String destinationCity;
  final DateTime departureAt;

  factory MessageConversationSummary.fromJson(Map<String, dynamic> json) {
    final bookingId = json['bookingId'];
    final bookingStatus = json['bookingStatus'];
    final originCity = json['originCity'];
    final destinationCity = json['destinationCity'];
    final departureAt = json['departureAt'];
    if (bookingId is! String ||
        bookingStatus is! String ||
        originCity is! String ||
        destinationCity is! String ||
        departureAt is! String) {
      throw const FormatException(
        'The server returned an invalid conversation summary.',
      );
    }
    return MessageConversationSummary(
      bookingId: bookingId,
      bookingStatus: bookingStatus,
      originCity: originCity,
      destinationCity: destinationCity,
      departureAt: DateTime.parse(departureAt),
    );
  }
}

abstract interface class MessagesRepository {
  Future<MessageConversationsPage> listConversations({required int page});
  Future<ChatMessagePage> listMessages(String bookingId, {String? beforeId});
  Future<ChatMessage> send(String bookingId, String content);
  Future<void> report(
    String bookingId, {
    String? messageId,
    required MessageReportReason reason,
    String? comment,
  });
}

class ApiMessagesRepository implements MessagesRepository {
  ApiMessagesRepository(this._client);

  final ApiClient _client;

  @override
  Future<MessageConversationsPage> listConversations({
    required int page,
  }) async {
    try {
      final response = await _client.dio.get<dynamic>(
        'me/messages/conversations',
        queryParameters: {'page': page, 'limit': 20},
      );
      if (response.data is! Map<String, dynamic>) {
        throw const FormatException(
          'The server returned invalid conversations.',
        );
      }
      return MessageConversationsPage.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<ChatMessagePage> listMessages(
    String bookingId, {
    String? beforeId,
  }) async {
    try {
      final response = await _client.dio.get<dynamic>(
        'bookings/$bookingId/messages',
        queryParameters: {
          'limit': 30,
          ...?(beforeId == null ? null : {'beforeId': beforeId}),
        },
      );
      if (response.data is! Map<String, dynamic>) {
        throw const FormatException('The server returned invalid messages.');
      }
      return ChatMessagePage.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<ChatMessage> send(String bookingId, String content) async {
    try {
      final response = await _client.dio.post<dynamic>(
        'bookings/$bookingId/messages',
        data: {'content': content},
      );
      if (response.data is! Map<String, dynamic>) {
        throw const FormatException('The server returned an invalid message.');
      }
      return ChatMessage.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<void> report(
    String bookingId, {
    String? messageId,
    required MessageReportReason reason,
    String? comment,
  }) async {
    try {
      await _client.dio.post<dynamic>(
        'bookings/$bookingId/reports',
        data: {
          'reason': reason.apiValue,
          'messageId': messageId,
          'comment': comment?.trim(),
        },
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }
}

class MessageConversationsKey {
  const MessageConversationsKey(this.page);

  final int page;

  @override
  bool operator ==(Object other) =>
      other is MessageConversationsKey && other.page == page;

  @override
  int get hashCode => page.hashCode;
}

class ChatMessagePageKey {
  const ChatMessagePageKey({required this.bookingId, this.beforeId});

  final String bookingId;
  final String? beforeId;

  @override
  bool operator ==(Object other) =>
      other is ChatMessagePageKey &&
      other.bookingId == bookingId &&
      other.beforeId == beforeId;

  @override
  int get hashCode => Object.hash(bookingId, beforeId);
}

final messagesRepositoryProvider = Provider<MessagesRepository>(
  (ref) => ApiMessagesRepository(ref.watch(apiClientProvider)),
);

final messageConversationsProvider = FutureProvider.autoDispose
    .family<MessageConversationsPage, MessageConversationsKey>(
      (ref, key) => ref
          .watch(messagesRepositoryProvider)
          .listConversations(page: key.page),
    );

final bookingMessagesProvider = FutureProvider.autoDispose
    .family<ChatMessagePage, ChatMessagePageKey>(
      (ref, key) => ref
          .watch(messagesRepositoryProvider)
          .listMessages(key.bookingId, beforeId: key.beforeId),
    );
