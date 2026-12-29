import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/app_avatar.dart';
import '../common/app_icons.dart';
import '../common/app_state_view.dart';
import '../theme/spacing.dart';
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
    final firstPage = ref.watch(
      messageConversationsProvider(const MessageConversationsKey(1)),
    );

    return Scaffold(
      appBar: AppBar(title: Text(strings.navMessages)),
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
              separatorBuilder: (_, _) => const SizedBox(height: 4),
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
                return Card(
                  child: ListTile(
                    key: Key('conversation-${conversation.conversationId}'),
                    leading: const AppAvatar(
                      radius: AppSpacing.avatarStandardRadius,
                      fallbackIcon: AppIcons.messages,
                    ),
                    title: Text(
                      '${conversation.originCity} → ${conversation.destinationCity}',
                    ),
                    subtitle: Text(
                      conversation.lastMessage?.content ??
                          strings.noMessagesYet,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          DateFormat(
                            'dd/MM HH:mm',
                            Localizations.localeOf(context).toLanguageTag(),
                          ).format(conversation.lastActivityAt.toLocal()),
                        ),
                        if (conversation.unreadCount > 0)
                          Badge(label: Text('${conversation.unreadCount}')),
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
