import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_failure.dart';
import '../core/providers.dart';
import '../trips/trip.dart';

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
    required this.conversationId,
    required this.tripId,
    required this.originCity,
    required this.destinationCity,
    required this.departureAt,
    required this.lastActivityAt,
    required this.unreadCount,
    required this.isBlocked,
    required this.otherTraveler,
    this.originCityId,
    this.destinationCityId,
    this.bookingId,
    this.bookingStatus,
    this.lastMessage,
  });

  final String conversationId;
  final String tripId;
  final String? bookingId;
  final String? bookingStatus;
  final String originCity;
  final String destinationCity;
  final int? originCityId;
  final int? destinationCityId;
  final DateTime departureAt;
  final DateTime lastActivityAt;
  final int unreadCount;
  final bool isBlocked;
  final PublicTraveler otherTraveler;
  final MessagePreview? lastMessage;

  factory MessageConversation.fromJson(Map<String, dynamic> json) {
    final conversationId = json['conversationId'];
    final tripId = json['tripId'];
    final bookingId = json['bookingId'];
    final bookingStatus = json['bookingStatus'];
    final originCity = json['originCity'];
    final destinationCity = json['destinationCity'];
    final originCityId = json['originCityId'];
    final destinationCityId = json['destinationCityId'];
    final departureAt = json['departureAt'];
    final lastActivityAt = json['lastActivityAt'];
    final unreadCount = json['unreadCount'];
    final isBlocked = json['isBlocked'];
    final otherTraveler = json['otherTraveler'];
    final lastMessage = json['lastMessage'];
    if (conversationId is! String ||
        tripId is! String ||
        (bookingId != null && bookingId is! String) ||
        (bookingStatus != null && bookingStatus is! String) ||
        originCity is! String ||
        destinationCity is! String ||
        (originCityId != null && originCityId is! int) ||
        (destinationCityId != null && destinationCityId is! int) ||
        departureAt is! String ||
        lastActivityAt is! String ||
        unreadCount is! int ||
        isBlocked is! bool ||
        otherTraveler is! Map<String, dynamic> ||
        (lastMessage != null && lastMessage is! Map<String, dynamic>)) {
      throw const FormatException(
        'The server returned an invalid conversation.',
      );
    }
    return MessageConversation(
      conversationId: conversationId,
      tripId: tripId,
      bookingId: bookingId as String?,
      bookingStatus: bookingStatus as String?,
      originCity: originCity,
      destinationCity: destinationCity,
      originCityId: originCityId as int?,
      destinationCityId: destinationCityId as int?,
      departureAt: DateTime.parse(departureAt),
      lastActivityAt: DateTime.parse(lastActivityAt),
      unreadCount: unreadCount,
      isBlocked: isBlocked,
      otherTraveler: PublicTraveler.fromJson(otherTraveler),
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
    required this.conversationId,
    required this.tripId,
    required this.originCity,
    required this.destinationCity,
    required this.departureAt,
    required this.tripStatus,
    required this.isBlocked,
    required this.otherTraveler,
    this.originCityId,
    this.destinationCityId,
    this.bookingId,
    this.bookingStatus,
    this.departureLocalAt,
    this.arrivalLocalAt,
  });

  final String conversationId;
  final String tripId;
  final String? bookingId;
  final String? bookingStatus;
  final String originCity;
  final String destinationCity;
  final int? originCityId;
  final int? destinationCityId;
  final DateTime departureAt;
  final String tripStatus;
  final String? departureLocalAt;
  final String? arrivalLocalAt;
  final bool isBlocked;
  final PublicTraveler otherTraveler;
  bool get isObsolete =>
      tripStatus == 'CANCELLED' ||
      tripStatus == 'COMPLETED' ||
      !departureAt.isAfter(DateTime.now());

  factory MessageConversationSummary.fromJson(Map<String, dynamic> json) {
    final conversationId = json['conversationId'];
    final tripId = json['tripId'];
    final bookingId = json['bookingId'];
    final bookingStatus = json['bookingStatus'];
    final originCity = json['originCity'];
    final destinationCity = json['destinationCity'];
    final originCityId = json['originCityId'];
    final destinationCityId = json['destinationCityId'];
    final departureAt = json['departureAt'];
    final tripStatus = json['tripStatus'];
    final departureLocalAt = json['departureLocalAt'];
    final arrivalLocalAt = json['arrivalLocalAt'];
    final isBlocked = json['isBlocked'];
    final otherTraveler = json['otherTraveler'];
    if (conversationId is! String ||
        tripId is! String ||
        (bookingId != null && bookingId is! String) ||
        (bookingStatus != null && bookingStatus is! String) ||
        originCity is! String ||
        destinationCity is! String ||
        (originCityId != null && originCityId is! int) ||
        (destinationCityId != null && destinationCityId is! int) ||
        departureAt is! String ||
        tripStatus is! String ||
        (departureLocalAt != null && departureLocalAt is! String) ||
        (arrivalLocalAt != null && arrivalLocalAt is! String) ||
        isBlocked is! bool ||
        otherTraveler is! Map<String, dynamic>) {
      throw const FormatException(
        'The server returned an invalid conversation summary.',
      );
    }
    return MessageConversationSummary(
      conversationId: conversationId,
      tripId: tripId,
      bookingId: bookingId as String?,
      bookingStatus: bookingStatus as String?,
      originCity: originCity,
      destinationCity: destinationCity,
      originCityId: originCityId as int?,
      destinationCityId: destinationCityId as int?,
      departureAt: DateTime.parse(departureAt),
      tripStatus: tripStatus,
      departureLocalAt: departureLocalAt as String?,
      arrivalLocalAt: arrivalLocalAt as String?,
      isBlocked: isBlocked,
      otherTraveler: PublicTraveler.fromJson(otherTraveler),
    );
  }
}

abstract interface class MessagesRepository {
  Future<MessageConversationSummary> openTripConversation(String tripId);
  Future<MessageConversationsPage> listConversations({required int page});
  Future<ChatMessagePage> listMessages(
    String conversationId, {
    String? beforeId,
  });
  Future<ChatMessage> send(String conversationId, String content);
  Future<void> report(
    String conversationId, {
    String? messageId,
    required MessageReportReason reason,
    String? comment,
  });
  Future<void> block(String conversationId);
}

class ApiMessagesRepository implements MessagesRepository {
  ApiMessagesRepository(this._client);

  final ApiClient _client;

  @override
  Future<MessageConversationSummary> openTripConversation(String tripId) async {
    try {
      final response = await _client.dio.post<dynamic>(
        'me/messages/trips/$tripId/conversation',
      );
      if (response.data is! Map<String, dynamic>) {
        throw const FormatException(
          'The server returned an invalid conversation.',
        );
      }
      return MessageConversationSummary.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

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
    String conversationId, {
    String? beforeId,
  }) async {
    try {
      final response = await _client.dio.get<dynamic>(
        'messages/conversations/$conversationId/messages',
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
  Future<ChatMessage> send(String conversationId, String content) async {
    try {
      final response = await _client.dio.post<dynamic>(
        'messages/conversations/$conversationId/messages',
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
    String conversationId, {
    String? messageId,
    required MessageReportReason reason,
    String? comment,
  }) async {
    try {
      await _client.dio.post<dynamic>(
        'messages/conversations/$conversationId/reports',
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

  @override
  Future<void> block(String conversationId) async {
    try {
      await _client.dio.post<dynamic>(
        'messages/conversations/$conversationId/block',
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
  const ChatMessagePageKey({required this.conversationId, this.beforeId});

  final String conversationId;
  final String? beforeId;

  @override
  bool operator ==(Object other) =>
      other is ChatMessagePageKey &&
      other.conversationId == conversationId &&
      other.beforeId == beforeId;

  @override
  int get hashCode => Object.hash(conversationId, beforeId);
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
          .listMessages(key.conversationId, beforeId: key.beforeId),
    );
