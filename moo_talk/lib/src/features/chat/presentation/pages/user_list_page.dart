import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nes_ui/nes_ui.dart';

import '../../domain/entities/chat_user.dart';
import '../providers/chat_provider.dart';
import 'conversation_page.dart';

class UserListPage extends ConsumerStatefulWidget {
  const UserListPage({super.key});

  @override
  ConsumerState<UserListPage> createState() => _UserListPageState();
}

class _UserListPageState extends ConsumerState<UserListPage> {
  bool _isLoading = false;

  Future<void> _openChat(ChatUser user) async {
    setState(() => _isLoading = true);
    try {
      final conversation = await ref
          .read(chatRepositoryProvider)
          .createConversation(participantIds: [user.id]);
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ConversationPage(conversation: conversation),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      NesSnackbar.show(
        context,
        text: 'Could not open chat: $e',
        type: NesSnackbarType.error,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(usersProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0B1020),
      body: Stack(
        children: [
          usersAsync.when(
            loading: () => const Center(child: NesHourglassLoadingIndicator()),
            error: (error, _) => Center(
              child: Text(
                'Could not load users: $error',
                style: const TextStyle(color: Color(0xFFFF4D8D)),
              ),
            ),
            data: (users) {
              if (users.isEmpty) {
                return const Center(
                  child: Text(
                    'No other users found.',
                    style: TextStyle(color: Color(0xFFE6EAF2)),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: users.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final user = users[index];
                  return _UserTile(user: user, onTap: () => _openChat(user));
                },
              );
            },
          ),
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.25),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({required this.user, required this.onTap});

  final ChatUser user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF151A2E),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: const Color(0xFF8B5CF6),
                    child: Text(
                      user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                      style: const TextStyle(
                        color: Color(0xFFE6EAF2),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: user.online
                          ? const Color(0xFF34D399)
                          : const Color(0xFF9CA3AF),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF0B1020),
                        width: 2,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: const TextStyle(
                        color: Color(0xFFE6EAF2),
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.online ? 'Online' : 'Offline',
                      style: TextStyle(
                        color: user.online
                            ? const Color(0xFF34D399)
                            : const Color(0xFF9CA3AF),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chat_bubble_outline, color: Color(0xFF8B5CF6)),
            ],
          ),
        ),
      ),
    );
  }
}
