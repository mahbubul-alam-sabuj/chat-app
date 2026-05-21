import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nes_ui/nes_ui.dart';

import '../../domain/entities/chat_user.dart';
import '../providers/chat_provider.dart';
import 'conversation_page.dart';

class NewChatPage extends ConsumerStatefulWidget {
  const NewChatPage({super.key});

  @override
  ConsumerState<NewChatPage> createState() => _NewChatPageState();
}

class _NewChatPageState extends ConsumerState<NewChatPage> {
  final Set<int> _selectedIds = {};
  bool _isCreating = false;

  void _toggle(ChatUser user) {
    setState(() {
      if (_selectedIds.contains(user.id)) {
        _selectedIds.remove(user.id);
      } else {
        _selectedIds.add(user.id);
      }
    });
  }

  Future<void> _create(List<ChatUser> allUsers) async {
    if (_selectedIds.isEmpty) return;

    if (_selectedIds.length == 1) {
      await _doCreate(participantIds: _selectedIds.toList());
    } else {
      final nameController = TextEditingController();
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF151A2E),
          title: const Text(
            'Group name',
            style: TextStyle(color: Color(0xFFE6EAF2)),
          ),
          content: TextField(
            controller: nameController,
            autofocus: true,
            style: const TextStyle(color: Color(0xFFE6EAF2)),
            decoration: InputDecoration(
              hintText: 'Enter group name',
              hintStyle: TextStyle(
                color: const Color(0xFFE6EAF2).withValues(alpha: 0.5),
              ),
              enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Color(0xFF8B5CF6)),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Color(0xFF22D3EE)),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text(
                'Cancel',
                style: TextStyle(color: Color(0xFFFF4D8D)),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text(
                'Create',
                style: TextStyle(color: Color(0xFF22D3EE)),
              ),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      await _doCreate(
        participantIds: _selectedIds.toList(),
        name: nameController.text.trim().isEmpty
            ? null
            : nameController.text.trim(),
      );
    }
  }

  Future<void> _doCreate({
    required List<int> participantIds,
    String? name,
  }) async {
    setState(() => _isCreating = true);
    try {
      final conversation = await ref
          .read(chatRepositoryProvider)
          .createConversation(participantIds: participantIds, name: name);

      ref.read(conversationsProvider.notifier).refresh();

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ConversationPage(conversation: conversation),
        ),
      );
    } catch (e) {
      setState(() => _isCreating = false);
      if (!mounted) return;
      NesSnackbar.show(
        context,
        text: 'Failed to create chat: $e',
        type: NesSnackbarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(usersProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0B1020),
      appBar: AppBar(
        title: const Text('New Chat'),
        leading: Center(
          child: NesButton(
            type: NesButtonType.normal,
            onPressed: () => Navigator.of(context).pop(),
            child: NesIcon(iconData: NesIcons.thinArrowLeft),
          ),
        ),
        actions: [
          if (_selectedIds.isNotEmpty)
            _isCreating
                ? const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  )
                : TextButton(
                    onPressed: () => usersAsync.whenData(_create),
                    child: Text(
                      _selectedIds.length == 1 ? 'Open DM' : 'Create Group',
                      style: const TextStyle(
                        color: Color(0xFF22D3EE),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
        ],
      ),
      body: usersAsync.when(
        loading: () => const Center(child: NesHourglassLoadingIndicator()),
        error: (e, _) => Center(
          child: Text(
            'Could not load users: $e',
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
          return Column(
            children: [
              if (_selectedIds.isNotEmpty)
                Container(
                  width: double.infinity,
                  color: const Color(0xFF151A2E),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Text(
                    '${_selectedIds.length} selected',
                    style: const TextStyle(
                      color: Color(0xFF8B5CF6),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index];
                    final selected = _selectedIds.contains(user.id);
                    return _UserTile(
                      user: user,
                      selected: selected,
                      onTap: () => _toggle(user),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  const _UserTile({
    required this.user,
    required this.selected,
    required this.onTap,
  });

  final ChatUser user;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? const Color(0xFF1E1644) : const Color(0xFF151A2E),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                          color: const Color(0xFF151A2E),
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
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.online ? 'Online' : 'Offline',
                        style: TextStyle(
                          color: user.online
                              ? const Color(0xFF34D399)
                              : const Color(0xFF9CA3AF),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  const Icon(Icons.check_circle, color: Color(0xFF22D3EE))
                else
                  const Icon(Icons.circle_outlined, color: Color(0xFF8B5CF6)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
