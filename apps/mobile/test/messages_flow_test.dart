import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:safarbag_mobile/l10n/generated/app_localizations.dart';
import 'package:safarbag_mobile/src/messages/booking_conversation_screen.dart';
import 'package:safarbag_mobile/src/messages/messages_repository.dart';
import 'package:safarbag_mobile/src/messages/messages_screen.dart';

void main() {
  testWidgets(
    'conversation list shows unread count and opens a paginated chat',
    (tester) async {
      final repository = _FakeMessagesRepository();
      final router = _messagesRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [messagesRepositoryProvider.overrideWithValue(repository)],
          child: _localizedRouter(router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Paris → Lyon'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      await tester.tap(find.byKey(const Key('conversation-conversation-1')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('booking-messages-list')), findsOneWidget);
      expect(find.text('Bonjour'), findsOneWidget);
      expect(find.byKey(const Key('load-older-messages')), findsOneWidget);
      await tester.tap(find.byKey(const Key('load-older-messages')));
      await tester.pumpAndSettle();
      expect(repository.lastBeforeId, 'message-1');
      expect(find.byKey(const Key('load-older-messages')), findsNothing);
    },
  );

  testWidgets('chat sends messages and reports messages and conversations', (
    tester,
  ) async {
    final repository = _FakeMessagesRepository();
    final router = _messagesRouter(initialLocation: '/messages/booking-1');
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [messagesRepositoryProvider.overrideWithValue(repository)],
        child: _localizedRouter(router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('message-input')), 'Bonjour');
    await tester.tap(find.byKey(const Key('send-message')));
    await tester.pumpAndSettle();
    expect(repository.sentMessages, ['Bonjour']);

    final requestsBeforeRefresh = repository.messageListCalls;
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();
    expect(repository.messageListCalls, greaterThan(requestsBeforeRefresh));

    await tester.longPress(find.byKey(const Key('message-message-1')));
    await tester.pumpAndSettle();
    expect(find.text('Signaler ce message'), findsOneWidget);
    await tester.tap(find.text('Arnaque ou paiement hors application'));
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('message-report-comment')),
      'Demande de virement externe.',
    );
    await tester.tap(find.byKey(const Key('submit-message-report')));
    await tester.pumpAndSettle();

    expect(repository.reports, hasLength(1));
    expect(repository.reports.single.messageId, 'message-1');
    expect(
      repository.reports.single.reason,
      MessageReportReason.scamOrOffPlatformPayment,
    );

    await tester.tap(find.byKey(const Key('conversation-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Signaler la conversation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Autre'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('submit-message-report')));
    await tester.pumpAndSettle();

    expect(repository.reports, hasLength(2));
    expect(repository.reports.last.messageId, isNull);
  });
}

GoRouter _messagesRouter({String initialLocation = '/messages'}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(
      path: '/messages',
      builder: (context, state) => const MessagesScreen(),
    ),
    GoRoute(
      path: '/messages/:conversationId',
      builder: (context, state) => BookingConversationScreen(
        conversationId: state.pathParameters['conversationId']!,
      ),
    ),
  ],
);

Widget _localizedRouter(GoRouter router) => MaterialApp.router(
  locale: const Locale('fr'),
  routerConfig: router,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: [
    ...AppLocalizations.localizationsDelegates,
    GlobalMaterialLocalizations.delegate,
  ],
);

class _ReportedTarget {
  const _ReportedTarget(this.messageId, this.reason, this.comment);

  final String? messageId;
  final MessageReportReason reason;
  final String? comment;
}

class _FakeMessagesRepository implements MessagesRepository {
  final List<String> sentMessages = [];
  final List<_ReportedTarget> reports = [];
  String? lastBeforeId;
  int messageListCalls = 0;

  final _conversation = MessageConversation(
    conversationId: 'conversation-1',
    tripId: 'trip-1',
    originCity: 'Paris',
    destinationCity: 'Lyon',
    departureAt: DateTime.utc(2030),
    lastActivityAt: DateTime.utc(2030),
    unreadCount: 1,
    isBlocked: false,
    lastMessage: MessagePreview(
      content: 'Bonjour',
      createdAt: DateTime.utc(2030),
      isMine: false,
    ),
  );

  @override
  Future<MessageConversationSummary> openTripConversation(
    String tripId,
  ) async => MessageConversationSummary(
    conversationId: 'conversation-1',
    tripId: tripId,
    originCity: 'Paris',
    destinationCity: 'Lyon',
    departureAt: DateTime.utc(2030),
    isBlocked: false,
  );

  @override
  Future<MessageConversationsPage> listConversations({
    required int page,
  }) async => MessageConversationsPage(
    conversations: page == 1 ? [_conversation] : const [],
    page: page,
    totalPages: 1,
  );

  @override
  Future<ChatMessagePage> listMessages(
    String conversationId, {
    String? beforeId,
  }) async {
    messageListCalls++;
    lastBeforeId = beforeId;
    return ChatMessagePage(
      conversation: MessageConversationSummary(
        conversationId: conversationId,
        tripId: 'trip-1',
        originCity: 'Paris',
        destinationCity: 'Lyon',
        departureAt: DateTime.utc(2030),
        isBlocked: false,
      ),
      messages: beforeId == null
          ? [
              ChatMessage(
                id: 'message-1',
                content: 'Bonjour',
                createdAt: DateTime.utc(2030),
                isMine: false,
              ),
            ]
          : const [],
      hasMore: beforeId == null,
      nextCursor: beforeId == null ? 'message-older' : null,
    );
  }

  @override
  Future<ChatMessage> send(String conversationId, String content) async {
    sentMessages.add(content);
    return ChatMessage(
      id: 'sent-${sentMessages.length}',
      content: content,
      createdAt: DateTime.utc(2030),
      isMine: true,
    );
  }

  @override
  Future<void> report(
    String conversationId, {
    String? messageId,
    required MessageReportReason reason,
    String? comment,
  }) async {
    reports.add(_ReportedTarget(messageId, reason, comment));
  }

  @override
  Future<void> block(String conversationId) async {}
}
