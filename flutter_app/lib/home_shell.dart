import 'package:flutter/material.dart';

import 'chat_group_page.dart';
import 'notification_service.dart';
import 'tabs/chats_tab.dart';
import 'tabs/contacts_tab.dart';
import 'tabs/discover_tab.dart';
import 'tabs/me_tab.dart';
import 'unread_store.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.onLogout});

  final Future<void> Function() onLogout;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    NotificationService.instance.pendingGroupOpen.addListener(_onGroupNotificationTap);
    _onGroupNotificationTap();
  }

  @override
  void dispose() {
    NotificationService.instance.pendingGroupOpen.removeListener(_onGroupNotificationTap);
    super.dispose();
  }

  void _onGroupNotificationTap() {
    final target = NotificationService.instance.pendingGroupOpen.value;
    if (target == null || !mounted) return;
    NotificationService.instance.clearPendingGroupOpen();
    setState(() => _index = 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChatGroupPage(
            groupId: target.groupId,
            title: (target.title == null || target.title!.trim().isEmpty) ? '群聊' : target.title!,
          ),
        ),
      );
    });
  }

  Widget _badgeIcon(Widget icon, int count) {
    if (count <= 0) return icon;
    final txt = count > 99 ? '99+' : '$count';
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        Positioned(
          right: -10,
          top: -5,
          child: Container(
            constraints: const BoxConstraints(minWidth: 18),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(10)),
            child: Text(
              txt,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const ChatsTab(),
          const ContactsTab(),
          const DiscoverTab(),
          MeTab(onLogout: widget.onLogout),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: [
          BottomNavigationBarItem(
            icon: ValueListenableBuilder<int>(
              valueListenable: UnreadStore.totalUnread,
              builder: (_, c, __) => _badgeIcon(const Icon(Icons.chat_bubble_outline), c),
            ),
            activeIcon: ValueListenableBuilder<int>(
              valueListenable: UnreadStore.totalUnread,
              builder: (_, c, __) => _badgeIcon(const Icon(Icons.chat_bubble), c),
            ),
            label: '微信',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.contacts_outlined),
            activeIcon: Icon(Icons.contacts),
            label: '通讯录',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            activeIcon: Icon(Icons.explore),
            label: '发现',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: '我',
          ),
        ],
      ),
    );
  }
}
