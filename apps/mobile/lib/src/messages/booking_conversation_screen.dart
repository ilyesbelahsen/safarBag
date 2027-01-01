import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/app_icons.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../bookings/bookings_repository.dart';
import '../core/api_failure.dart';
import 'message_report_dialog.dart';
import 'messages_repository.dart';
import '../trips/geo_city_catalog.dart';
import '../trips/public_traveler_avatar.dart';

class BookingConversationScreen extends ConsumerStatefulWidget {
  const BookingConversationScreen({required this.conversationId, super.key});

  final String conversationId;

  @override
  ConsumerState<BookingConversationScreen> createState() =>
      _BookingConversationScreenState();
}

class _BookingConversationScreenState
    extends ConsumerState<BookingConversationScreen> {
  final TextEditingController _messageController = TextEditingController();
  final List<ChatMessage> _olderMessages = [];
  late final Timer _pollingTimer;
  bool _sending = false;
  bool _blockedLocally = false;
  bool? _hasMoreOlder;
  bool _loadingOlder = false;

  ChatMessagePageKey get _latestKey =>
      ChatMessagePageKey(conversationId: widget.conversationId);

  @override
  void initState() {
    super.initState();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _refreshLatestMessages(),
    );
  }

  @override
  void dispose() {
    _pollingTimer.cancel();
    _messageController.dispose();
    super.dispose();
  }

  void _refreshLatestMessages() {
    if (!mounted) return;
    ref.invalidate(bookingMessagesProvider(_latestKey));
  }

  List<ChatMessage> _combinedMessages(ChatMessagePage latestPage) {
    final byId = <String, ChatMessage>{
      for (final message in _olderMessages) message.id: message,
      for (final message in latestPage.messages) message.id: message,
    };
    final messages = byId.values.toList()
      ..sort((a, b) {
        final dateOrder = a.createdAt.compareTo(b.createdAt);
        return dateOrder != 0 ? dateOrder : a.id.compareTo(b.id);
      });
    return messages;
  }

  Future<void> _loadOlder(ChatMessagePage latestPage) async {
    final messages = _combinedMessages(latestPage);
    if (_loadingOlder || messages.isEmpty) return;
    setState(() => _loadingOlder = true);
    try {
      final olderPage = await ref
          .read(messagesRepositoryProvider)
          .listMessages(widget.conversationId, beforeId: messages.first.id);
      if (!mounted) return;
      setState(() {
        _olderMessages.insertAll(0, olderPage.messages);
        _hasMoreOlder = olderPage.hasMore;
      });
    } catch (error) {
      if (!mounted) return;
      _showRequestError(error);
    } finally {
      if (mounted) setState(() => _loadingOlder = false);
    }
  }

  Future<void> _sendMessage() async {
    final content = _messageController.text.trim();
    if (content.isEmpty || content.length > 2_000 || _sending) return;
    setState(() => _sending = true);
    try {
      await ref
          .read(messagesRepositoryProvider)
          .send(widget.conversationId, content);
      if (!mounted) return;
      _messageController.clear();
      ref.invalidate(bookingMessagesProvider(_latestKey));
      ref.invalidate(
        messageConversationsProvider(const MessageConversationsKey(1)),
      );
    } catch (error) {
      if (mounted) _showRequestError(error);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _report({String? messageId}) async {
    final draft = await showMessageReportDialog(
      context,
      isMessage: messageId != null,
    );
    if (draft == null || !mounted) return;
    try {
      await ref
          .read(messagesRepositoryProvider)
          .report(
            widget.conversationId,
            messageId: messageId,
            reason: draft.reason,
            comment: draft.comment,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).reportSubmitted)),
      );
    } catch (error) {
      if (mounted) _showRequestError(error);
    }
  }

  Future<void> _showMessagingSafety() async {
    final strings = AppLocalizations.of(context);
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: Text(strings.messageSafetyTitle),
            leading: IconButton(
              tooltip: strings.cancel,
              onPressed: () => Navigator.of(dialogContext).pop(),
              icon: const Icon(AppIcons.close),
            ),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(AppIcons.shield, size: 48),
                  const SizedBox(height: 20),
                  Text(
                    strings.messageSafetyNotice,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(dialogContext).pop('block'),
                    child: Text(strings.blockTraveler),
                  ),
                  FilledButton(
                    key: const Key('messaging-safety-report'),
                    onPressed: () => Navigator.of(dialogContext).pop('report'),
                    child: Text(strings.reportConversation),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'report') await _report();
    if (action == 'block') await _block();
  }

  Future<void> _block() async {
    final strings = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.blockTraveler),
        content: Text(strings.blockTravelerConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            key: const Key('confirm-block-traveler'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.blockTraveler),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(messagesRepositoryProvider).block(widget.conversationId);
      if (!mounted) return;
      setState(() => _blockedLocally = true);
      _refreshLatestMessages();
      ref.invalidate(
        messageConversationsProvider(const MessageConversationsKey(1)),
      );
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.travelerBlocked)));
    } catch (error) {
      if (mounted) _showRequestError(error);
    }
  }

  void _showRequestError(Object error) {
    final strings = AppLocalizations.of(context);
    final message = error is ApiFailure &&
            error.responseCode == 'MESSAGE_CONTACT_INFO_BLOCKED'
        ? strings.messageContactInfoBlocked
        : error is ApiFailure && error.statusCode == 409
        ? strings.reportDuplicate
        : error is ApiFailure && error.statusCode == 429
        ? strings.rateLimitError
        : strings.genericError;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    ref.listen(bookingMessagesProvider(_latestKey), (_, next) {
      if (next.hasValue) {
        ref.invalidate(
          messageConversationsProvider(const MessageConversationsKey(1)),
        );
        ref.invalidate(activitySummaryProvider);
      }
    });
    final page = ref.watch(bookingMessagesProvider(_latestKey));
    final summary = page.asData?.value.conversation;
    final cityCatalog = ref.watch(geoCityCatalogProvider).value;
    final languageCode = Localizations.localeOf(context).languageCode;
    final blocked = _blockedLocally || summary?.isBlocked == true;

    return Scaffold(
      appBar: AppBar(
        title: summary == null
            ? Text(strings.navMessages)
            : InkWell(
                key: const Key('conversation-person-profile'),
                onTap: () => context.pushNamed(
                  'publicTraveler',
                  pathParameters: {'travelerId': summary.otherTraveler.id},
                ),
                child: Row(
                  children: [
                    PublicTravelerAvatar(
                      travelerId: summary.otherTraveler.id,
                      firstName: summary.otherTraveler.firstName,
                      radius: 20,
                      photoAvailable:
                          summary.otherTraveler.profilePhotoAvailable,
                      identityVerified: summary.otherTraveler.identityVerified,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            summary.otherTraveler.firstName ??
                                strings.travelerNameUnavailable,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          if (summary.otherTraveler.rating case final rating?
                              when summary.otherTraveler.reviewCount > 0)
                            Row(
                              children: [
                                Icon(
                                  AppIcons.star,
                                  size: 14,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '${NumberFormat('0.0', Localizations.localeOf(context).toLanguageTag()).format(rating)}/5',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            )
                          else
                            Text(
                              strings.newTraveler,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        actions: [
          IconButton(
            key: const Key('conversation-menu'),
            tooltip: strings.messageSafetyTitle,
            onPressed: _showMessagingSafety,
            icon: const Icon(Icons.more_vert),
          ),
        ],
      ),
      body: Column(
        children: [
          if (summary != null)
            summary.isObsolete
                ? _ObsoleteTripNotice(message: strings.conversationTripObsolete)
                : _ConversationTripLink(
                    summary: summary,
                    cityCatalog: cityCatalog,
                    languageCode: languageCode,
                  ),
          Expanded(
            child: page.when(
              loading: () => Center(
                child: Semantics(
                  label: strings.loading,
                  child: const CircularProgressIndicator(),
                ),
              ),
              error: (_, _) => Center(
                child: TextButton(
                  key: const Key('retry-messages'),
                  onPressed: _refreshLatestMessages,
                  child: Text(strings.retry),
                ),
              ),
              data: (latestPage) {
                final messages = _combinedMessages(latestPage);
                final hasMore = _hasMoreOlder ?? latestPage.hasMore;
                if (blocked) {
                  return Column(
                    children: [
                      MaterialBanner(
                        content: Text(strings.conversationBlocked),
                        actions: const [SizedBox.shrink()],
                      ),
                      Expanded(
                        child: messages.isEmpty
                            ? Center(child: Text(strings.noMessagesYet))
                            : _messagesList(messages, hasMore, latestPage),
                      ),
                    ],
                  );
                }
                if (messages.isEmpty) {
                  return Center(child: Text(strings.noMessagesYet));
                }
                return _messagesList(messages, hasMore, latestPage);
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('message-input'),
                      controller: _messageController,
                      enabled: !blocked,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 2_000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: strings.messageInputHint,
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    key: const Key('send-message'),
                    onPressed: _sending || blocked ? null : _sendMessage,
                    tooltip: strings.sendMessage,
                    icon: _sending
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(AppIcons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _messagesList(
    List<ChatMessage> messages,
    bool hasMore,
    ChatMessagePage latestPage,
  ) {
    final strings = AppLocalizations.of(context);
    return ListView.builder(
      key: const Key('booking-messages-list'),
      reverse: true,
      padding: const EdgeInsets.all(16),
      itemCount: messages.length + (hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == messages.length) {
          return Center(
            child: TextButton(
              key: const Key('load-older-messages'),
              onPressed: _loadingOlder ? null : () => _loadOlder(latestPage),
              child: Text(
                _loadingOlder ? strings.loading : strings.loadOlderMessages,
              ),
            ),
          );
        }
        final message = messages[messages.length - index - 1];
        return _MessageBubble(
          message: message,
          onReport: message.isMine
              ? null
              : () => _report(messageId: message.id),
        );
      },
    );
  }
}

class _ObsoleteTripNotice extends StatelessWidget {
  const _ObsoleteTripNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Material(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: colors.primary),
              const SizedBox(width: 8),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConversationTripLink extends StatelessWidget {
  const _ConversationTripLink({
    required this.summary,
    required this.cityCatalog,
    required this.languageCode,
  });

  final MessageConversationSummary summary;
  final GeoCityCatalog? cityCatalog;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final origin =
        cityCatalog?.formatCity(
          summary.originCityId,
          summary.originCity,
          languageCode,
        ) ??
        summary.originCity;
    final destination =
        cityCatalog?.formatCity(
          summary.destinationCityId,
          summary.destinationCity,
          languageCode,
        ) ??
        summary.destinationCity;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('conversation-trip-details'),
          onTap: () => context.pushNamed(
            'tripDetail',
            pathParameters: {'tripId': summary.tripId},
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '$origin → $destination',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(AppIcons.forward(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, this.onReport});

  final ChatMessage message;
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Align(
      alignment: message.isMine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: GestureDetector(
        key: Key('message-${message.id}'),
        onLongPress: onReport,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          margin: const EdgeInsets.symmetric(vertical: 5),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: message.isMine ? AppColors.action : AppColors.card,
            borderRadius: BorderRadius.circular(AppRadii.card),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(message.content),
              const SizedBox(height: 4),
              Text(
                DateFormat.Hm(locale).format(message.createdAt.toLocal()),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
