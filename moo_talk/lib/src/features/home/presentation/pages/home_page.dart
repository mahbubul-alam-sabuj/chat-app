import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nes_ui/nes_ui.dart';

import '../../../chat/presentation/pages/chat_list_page.dart';
import '../../../chat/presentation/pages/new_chat_page.dart';
import '../../../chat/presentation/pages/user_list_page.dart';
import 'profile_page.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _selectedIndex = 0;

  static const _tabs = [
    _HomeTab(label: 'Chats', icon: Icons.chat_bubble_outline),
    _HomeTab(label: 'Users', icon: Icons.group_outlined),
    _HomeTab(label: 'Profile', icon: Icons.person_outline),
  ];

  static final _pages = [
    const ChatListPage(useScaffold: false),
    const UserListPage(),
    const ProfilePage(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_tabs[_selectedIndex].label),
        centerTitle: true,
      ),
      body: SafeArea(child: _pages[_selectedIndex]),
      floatingActionButton: _selectedIndex == 0
          ? Padding(
              padding: const EdgeInsets.only(bottom: 8.0, right: 8.0),
              child: SizedBox(
                width: 58,
                height: 58,
                child: NesButton(
                  type: NesButtonType.primary,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const NewChatPage()),
                  ),
                  child: NesIcon(iconData: NesIcons.add),
                ),
              ),
            )
          : null,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        backgroundColor: Theme.of(context).colorScheme.surface,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Theme.of(
          context,
        ).colorScheme.onSurface.withValues(alpha: 0.7),
        items: _tabs
            .map(
              (tab) => BottomNavigationBarItem(
                icon: Icon(tab.icon),
                label: tab.label,
              ),
            )
            .toList(),
      ),
    );
  }
}

class _HomeTab {
  const _HomeTab({required this.label, required this.icon});

  final String label;
  final IconData icon;
}
