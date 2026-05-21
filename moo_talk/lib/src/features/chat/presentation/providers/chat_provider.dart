import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';

import '../../domain/entities/chat_user.dart';
import '../../domain/entities/conversation.dart';
import '../../domain/entities/message.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../data/datasources/chat_remote_datasource.dart';
import '../../data/repositories/chat_repository_impl.dart';
import '../../../../common/network/dio_provider.dart';
import '../../../../common/network/token_provider.dart';
import '../../../../common/network/websocket_service.dart';
import '../../../../common/database/local_database.dart';
import '../../../../common/database/models/local_message.dart';
import '../../data/models/chat_mappers.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

final chatRemoteDataSourceProvider = Provider((ref) {
  return ChatRemoteDataSource(ref.watch(dioProvider));
});

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepositoryImpl(
    remoteDataSource: ref.watch(chatRemoteDataSourceProvider),
    isar: ref.watch(isarProvider),
  );
});

final wsServiceProvider = Provider<WebSocketService?>((ref) {
  final token = ref.watch(tokenProvider);
  if (token == null || token.isEmpty) return null;
  final service = WebSocketService(token: token);
  service.connect();
  ref.onDispose(service.dispose);
  return service;
});

final wsEventsProvider = StreamProvider<Map<String, dynamic>>((ref) {
  final service = ref.watch(wsServiceProvider);
  if (service == null) return const Stream.empty();
  return service.events;
});

final chatSyncManagerProvider = Provider<void>((ref) {
  final repo = ref.watch(chatRepositoryProvider);
  final isar = ref.watch(isarProvider);

  ref.listen<AsyncValue<Map<String, dynamic>>>(wsEventsProvider, (_, next) {
    next.whenData((event) async {
      print('WS Event Received: ${event['type']}');
      final type = event['type'] as String?;
      final payload = event['payload'] as Map<String, dynamic>?;

      if (type == 'message.created' && payload != null) {
        final msg = Message.fromJson(payload);

        print('WS Message Created: ${msg.content}');
        await isar.writeTxn(() async {
          await isar.collection<LocalMessage>().put(msg.toLocal());
        });

        final myUserId = ref.read(authNotifierProvider).value?.id;
        final incrementUnread = myUserId != null && msg.fromUserId != myUserId;
        await repo.updateConversationPreview(
          conversationId: msg.conversationId,
          lastMessage: msg.content,
          lastSyncedAt: msg.createdAt,
          incrementUnread: incrementUnread,
        );
      } else if (type != null &&
          (type.startsWith('conversation.') || type.startsWith('group.')) &&
          type != 'conversation.read' &&
          type != 'group.read') {
        await repo.fetchConversations();
      } else if (type == 'message.read' && payload != null) {
        final messageIds =
            (payload['messageIds'] as List<dynamic>?)
                ?.whereType<int>()
                .toList() ??
            [];
        final conversationReadTimes =
            (payload['conversationReadTimes'] as List<dynamic>?)
                ?.whereType<Map<String, dynamic>>()
                .toList() ??
            [];

        if (messageIds.isNotEmpty || conversationReadTimes.isNotEmpty) {
          final myUserId = ref.read(authNotifierProvider).value?.id;
          if (myUserId == null) return;

          await isar.writeTxn(() async {
            for (final id in messageIds) {
              final localMessage = await isar
                  .collection<LocalMessage>()
                  .getByRemoteId(id);
              if (localMessage != null && localMessage.fromUserId == myUserId) {
                localMessage.status = 'READ';
                await isar.collection<LocalMessage>().put(localMessage);
              }
            }

            for (final entry in conversationReadTimes) {
              final conversationId = entry['conversationId'] as int?;
              final lastReadAtString = entry['lastReadAt'] as String?;
              if (conversationId == null || lastReadAtString == null) continue;

              final lastReadAt = DateTime.parse(lastReadAtString).toLocal();
              final messages = await isar.localMessages
                  .where()
                  .conversationIdEqualTo(conversationId)
                  .sortByConversationId()
                  .findAll();

              for (final localMessage in messages) {
                if (localMessage.fromUserId != myUserId ||
                    localMessage.createdAt.isAfter(lastReadAt)) {
                  continue;
                }
                localMessage.status = 'READ';
                await isar.collection<LocalMessage>().put(localMessage);
              }
            }
          });
        }
      }
    });
  });

  Future.microtask(() {
    repo.fetchConversations();
  });
});

class ConversationsNotifier
    extends StateNotifier<AsyncValue<List<Conversation>>> {
  ConversationsNotifier(this._ref) : super(const AsyncValue.loading()) {
    _init();
  }

  final Ref _ref;
  StreamSubscription? _sub;

  void _init() {
    _ref.read(chatRepositoryProvider).fetchConversations();

    _sub = _ref
        .read(chatRepositoryProvider)
        .watchConversations()
        .listen(
          (list) {
            if (mounted) state = AsyncValue.data(list);
          },
          onError: (e, st) {
            if (mounted) state = AsyncValue.error(e, st);
          },
        );

    _ref.listen<AsyncValue<Map<String, dynamic>>>(wsEventsProvider, (_, next) {
      next.whenData((event) {
        if (event['type'] == 'connection.established') {
          _ref.read(chatRepositoryProvider).fetchConversations();
        }
      });
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void refresh() => _ref.read(chatRepositoryProvider).fetchConversations();
}

final conversationsProvider =
    StateNotifierProvider<
      ConversationsNotifier,
      AsyncValue<List<Conversation>>
    >((ref) {
      ref.watch(authNotifierProvider);
      ref.watch(tokenProvider);

      ref.watch(chatSyncManagerProvider);

      return ConversationsNotifier(ref);
    });

class MessagesNotifier extends StateNotifier<AsyncValue<List<Message>>> {
  MessagesNotifier(this._ref, this._conversationId)
    : super(const AsyncValue.loading()) {
    _init();
  }

  final Ref _ref;
  final int _conversationId;
  StreamSubscription? _sub;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  bool _hasMarkedRead = false;

  void _init() {
    _ref.read(chatRepositoryProvider).fetchMessages(_conversationId);

    _sub = _ref
        .read(chatRepositoryProvider)
        .watchMessages(_conversationId)
        .listen(
          (list) {
            if (mounted) state = AsyncValue.data(list);
          },
          onError: (e, st) {
            if (mounted) state = AsyncValue.error(e, st);
          },
        );

    _ref.listen<AsyncValue<Map<String, dynamic>>>(wsEventsProvider, (_, next) {
      next.whenData((event) async {
        final type = event['type'] as String?;
        final payload = event['payload'] as Map<String, dynamic>?;

        if (type == 'connection.established') {
          _ref.read(chatRepositoryProvider).fetchMessages(_conversationId);
        }

        if (type == 'message.created' && payload != null) {
          final convId = payload['conversationId'] as int?;
          final senderId = payload['fromUserId'] as int?;
          final messageId = payload['messageId'] as int?;
          final myUserId = _ref.read(authNotifierProvider).value?.id;
          if (convId == _conversationId &&
              senderId != null &&
              myUserId != null &&
              senderId != myUserId &&
              messageId != null) {
            await _markMessagesRead([messageId]);
          }
        }
      });
    });
  }

  Future<void> loadMore() async {
    if (_isLoadingMore || !_hasMore) return;

    state.whenData((currentMessages) async {
      if (currentMessages.isEmpty) return;

      final firstId = currentMessages.first.id;
      if (firstId <= 0) return;

      _isLoadingMore = true;
      try {
        final messagesAfterLoad = await _ref
            .read(chatRepositoryProvider)
            .fetchMessages(_conversationId, beforeMessageId: firstId);

        if (messagesAfterLoad.length <= currentMessages.length) {
          _hasMore = false;
        }
      } catch (e) {
      } finally {
        _isLoadingMore = false;
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _markAllRead(List<Message> messages) async {
    if (_hasMarkedRead) return;

    final myUserId = _ref.read(authNotifierProvider).value?.id;
    if (myUserId == null) return;
    final ids = messages
        .where((m) => m.id > 0 && m.fromUserId != myUserId)
        .map((m) => m.id)
        .toList();
    if (ids.isEmpty) return;

    await _markMessagesRead(ids);
  }

  Future<void> _markMessagesRead(List<int> ids) async {
    if (ids.isEmpty) return;
    _hasMarkedRead = true;
    try {
      await _ref.read(chatRepositoryProvider).markMessagesRead(ids);
      await LocalDatabase.isar.writeTxn(() async {
        for (final id in ids) {
          final localMessage = await LocalDatabase.isar
              .collection<LocalMessage>()
              .getByRemoteId(id);
          if (localMessage != null) {
            localMessage.status = 'READ';
            await LocalDatabase.isar.collection<LocalMessage>().put(
              localMessage,
            );
          }
        }
      });
      if (mounted) _ref.read(conversationsProvider.notifier).refresh();
    } catch (_) {
      _hasMarkedRead = false;
    }
  }

  Future<void> sendMessage({
    required int myUserId,
    required String content,
  }) async {
    try {
      final requestId =
          '${DateTime.now().millisecondsSinceEpoch}-$_conversationId';
      await _ref
          .read(chatRepositoryProvider)
          .sendMessage(
            conversationId: _conversationId,
            fromUserId: myUserId,
            requestId: requestId,
            content: content,
            createdAt: DateTime.now(),
          );
    } catch (_) {}
  }

  Future<void> markAllRead() async {
    state.whenData((messages) async {
      await _markAllRead(messages);
    });
  }
}

final messagesProvider =
    StateNotifierProvider.family<
      MessagesNotifier,
      AsyncValue<List<Message>>,
      int
    >((ref, conversationId) {
      ref.watch(authNotifierProvider);
      ref.watch(tokenProvider);

      ref.watch(chatSyncManagerProvider);

      return MessagesNotifier(ref, conversationId);
    });

class TypingNotifier extends StateNotifier<bool> {
  TypingNotifier(this._ref, this._conversationId) : super(false) {
    _listenWs();
  }

  final Ref _ref;
  final int _conversationId;
  Timer? _clearTimer;

  void _listenWs() {
    _ref.listen<AsyncValue<Map<String, dynamic>>>(wsEventsProvider, (_, next) {
      next.whenData((event) {
        final type = event['type'] as String?;
        final payload = event['payload'] as Map<String, dynamic>?;
        if (type != 'typing.updated' || payload == null) return;
        final convId = payload['conversationId'] as int?;
        if (convId != _conversationId) return;

        final myUserId = _ref.read(authNotifierProvider).value?.id;
        final senderId = payload['userId'] as int?;
        if (myUserId != null && senderId == myUserId) return;
        final typing = payload['typing'] as bool? ?? false;
        state = typing;
        if (typing) {
          _clearTimer?.cancel();
          _clearTimer = Timer(const Duration(seconds: 6), () {
            if (mounted) state = false;
          });
        } else {
          _clearTimer?.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _clearTimer?.cancel();
    super.dispose();
  }
}

final typingProvider = StateNotifierProvider.family<TypingNotifier, bool, int>((
  ref,
  conversationId,
) {
  ref.watch(authNotifierProvider);
  ref.watch(tokenProvider);
  return TypingNotifier(ref, conversationId);
});

final usersProvider = FutureProvider<List<ChatUser>>((ref) {
  ref.watch(authNotifierProvider);
  ref.watch(tokenProvider);

  ref.listen(wsEventsProvider, (_, next) {
    next.whenData((event) {
      final type = event['type'] as String?;
      if (type == 'connection.established' || type == 'presence.updated') {
        ref.invalidateSelf();
      }
    });
  });

  return ref.watch(chatRepositoryProvider).fetchUsers();
});
