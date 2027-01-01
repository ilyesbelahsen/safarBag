import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/app_icons.dart';
import '../common/app_state_view.dart';
import '../theme/spacing.dart';
import '../trips/geo_city_catalog.dart';
import '../trips/public_traveler_avatar.dart';
import 'messages_repository.dart';

class MessagesScreen extends ConsumerStatefulWidget {
  const MessagesScreen({super.key});

  @override
  ConsumerState<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends ConsumerState<MessagesScreen> {
  final List<MessageConversation> _additionalConversations = [];
  late final Timer _pollingTimer;
  bool _loadingMore = false;
  int _nextPage = 2;

  @override
  void initState() {
    super.initState();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _refreshConversations(),
    );
  }

  @override
  void dispose() {
    _pollingTimer.cancel();
    super.dispose();
  }

  void _refreshConversations() {
    if (!mounted) return;
    setState(() {
      _additionalConversations.clear();
      _nextPage = 2;
    });
    ref.invalidate(
      messageConversationsProvider(const MessageConversationsKey(1)),
    );
  }

  Future<void> _loadMore(MessageConversationsPage firstPage) async {
    if (_loadingMore || _nextPage > firstPage.totalPages) return;
    setState(() => _loadingMore = true);
    try {
      final page = await ref.read(
        messageConversationsProvider(MessageConversationsKey(_nextPage)).future,
      );
      if (mounted) {
        setState(() {
          _additionalConversations.addAll(page.conversations);
          _nextPage = page.page + 1;
        });
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).genericError)),
      );
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final cityCatalog = ref.watch(geoCityCatalogProvider).value;
    final languageCode = Localizations.localeOf(context).languageCode;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final firstPage = ref.watch(
      messageConversationsProvider(const MessageConversationsKey(1)),
    );

    return Scaffold(
      appBar: AppBar(title: Text(strings.inboxTitle)),
      body: firstPage.when(
        loading: () => Center(
          child: Semantics(
            label: strings.loading,
            child: const CircularProgressIndicator(),
          ),
        ),
        error: (_, _) => Center(
          child: TextButton(
            key: const Key('retry-conversations'),
            onPressed: () => ref.invalidate(
              messageConversationsProvider(const MessageConversationsKey(1)),
            ),
            child: Text(strings.retry),
          ),
        ),
        data: (page) {
          final conversations = [
            ...page.conversations,
            ..._additionalConversations,
          ];
          if (conversations.isEmpty) {
            return AppStateView(
              icon: AppIcons.messages,
              message: strings.noConversations,
            );
          }
          final hasMore = _nextPage <= page.totalPages;
          return RefreshIndicator(
            onRefresh: () async {
              setState(() {
                _additionalConversations.clear();
                _nextPage = 2;
              });
              final refreshedPage = await ref.refresh(
                messageConversationsProvider(const MessageConversationsKey(1))
                    .future,
              );
              if (mounted) {
                setState(() => _nextPage = refreshedPage.page + 1);
              }
            },
            child: ListView.separated(
              key: const Key('messages-conversations-list'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              itemCount: conversations.length + (hasMore ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                if (index == conversations.length) {
                  return Center(
                    child: TextButton(
                      onPressed: _loadingMore ? null : () => _loadMore(page),
                      child: Text(
                        _loadingMore
                            ? strings.loading
                            : strings.loadMoreConversations,
                      ),
                    ),
                  );
                }
                final conversation = conversations[index];
                final route =
                    '${cityCatalog?.formatCity(conversation.originCityId, conversation.originCity, languageCode) ?? conversation.originCity} → '
                    '${cityCatalog?.formatCity(conversation.destinationCityId, conversation.destinationCity, languageCode) ?? conversation.destinationCity}';
                final lastMessageAt =
                    conversation.lastMessage?.createdAt ??
                    conversation.lastActivityAt;
                return Card(
                  child: ListTile(
                    key: Key('conversation-${conversation.conversationId}'),
                    title: Text(
                      conversation.otherTraveler.firstName ??
                          strings.travelerNameUnavailable,
                      textAlign: TextAlign.start,
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          route,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.start,
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Text(
                              DateFormat(
                                'dd/MM HH:mm',
                                locale,
                              ).format(lastMessageAt.toLocal()),
                            ),
                            if (conversation.unreadCount > 0) ...[
                              const SizedBox(width: 8),
                              Badge(label: Text('${conversation.unreadCount}')),
                            ],
                          ],
                        ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        PublicTravelerAvatar(
                          key: Key(
                            'conversation-avatar-${conversation.conversationId}',
                          ),
                          travelerId: conversation.otherTraveler.id,
                          firstName: conversation.otherTraveler.firstName,
                          radius: AppSpacing.avatarStandardRadius,
                          photoAvailable:
                              conversation.otherTraveler.profilePhotoAvailable,
                          identityVerified:
                              conversation.otherTraveler.identityVerified,
                        ),
                        const SizedBox(width: 8),
                        Icon(AppIcons.forward(context)),
                      ],
                    ),
                    onTap: () {
                      setState(() {
                        _additionalConversations.clear();
                        _nextPage = 2;
                      });
                      context.push('/messages/${conversation.conversationId}');
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
