import 'package:flutter/material.dart';

import '../api_client.dart';
import '../chat_group_page.dart';
import '../chat_private_page.dart';
import '../friend_requests_page.dart';
import '../groups_page.dart';
import '../scan_page.dart';
import '../scan_util.dart';
import '../suggest_friends_page.dart';
import '../unread_store.dart';
import '../ws_client.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:async';
import '../avatar_utils.dart';
import '../thread_store.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

class ChatsTab extends StatefulWidget {
  const ChatsTab({super.key});

  @override
  State<ChatsTab> createState() => _ChatsTabState();
}

class _ChatsTabState extends State<ChatsTab> {
  Timer? _timer;
  StreamSubscription? _wsSub;
  Set<String> _pinned = <String>{};
  Set<String> _deleted = <String>{};
  List<Map<String, dynamic>> _threads = <Map<String, dynamic>>[];
  bool _initialLoading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadThreadLocalState();
    _reload();
    _bootWs();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _reload(silent: true));
  }

  Future<void> _loadThreadLocalState() async {
    final p = await ThreadStore.pinned();
    final d = await ThreadStore.deleted();
    if (!mounted) return;
    setState(() {
      _pinned = p;
      _deleted = d;
    });
  }

  Future<void> _bootWs() async {
    await WsClient.instance.ensureConnected();
    _wsSub?.cancel();
    _wsSub = WsClient.instance.messages.listen((evt) {
      if (evt['_type'] == 'inbox') {
        _reload(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _wsSub?.cancel();
    super.dispose();
  }

  Future<void> _reload({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        _initialLoading = _threads.isEmpty;
        _loadError = null;
      });
    }
    try {
      final data = await ApiClient.instance.get('/api/chat/threads');
      final list = (data as List?) ?? [];
      final out = <Map<String, dynamic>>[];
      for (final it in list) {
        if (it is Map<String, dynamic>) out.add(it);
      }
      await UnreadStore.syncFromThreads(out);
      if (!mounted) return;
      setState(() {
        _threads = out;
        _initialLoading = false;
        _loadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _initialLoading = false;
        _loadError = e.toString();
      });
    }
  }

  String _formatThreadTime(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final dt = DateTime.tryParse(raw);
    if (dt == null) return '';
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final yesterdayStart = todayStart.subtract(const Duration(days: 1));
    final d = dt.toLocal();
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    final hm = '$hh:$mm';
    if (!d.isBefore(todayStart)) return hm;
    if (!d.isBefore(yesterdayStart)) return '昨天 $hm';
    const w = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return '${w[d.weekday - 1]} $hm';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('聊天'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.add),
            onSelected: (v) async {
              if (v == 'add_friend') {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SuggestFriendsPage()),
                );
                _reload();
                return;
              }
              if (v == 'friend_requests') {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FriendRequestsPage()),
                );
                _reload();
                return;
              }
              if (v == 'group_chat') {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const GroupsPage()),
                );
                _reload();
                return;
              }
              if (v == 'join_group') {
                await _joinGroupByCodeDialog();
                _reload();
                return;
              }
              if (v == 'friend_code') {
                await _friendCodeDialog();
                _reload();
                return;
              }
              if (v == 'scan') {
                await _scanByCamera();
                _reload();
                return;
              }
            },
            itemBuilder: (ctx) => const [
              PopupMenuItem(
                value: 'add_friend',
                child: Row(
                  children: [
                    Icon(Icons.person_add_alt_1_outlined, size: 20),
                    SizedBox(width: 10),
                    Text('添加好友'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'friend_requests',
                child: Row(
                  children: [
                    Icon(Icons.mail_outline, size: 20),
                    SizedBox(width: 10),
                    Text('好友申请'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'group_chat',
                child: Row(
                  children: [
                    Icon(Icons.chat_outlined, size: 20),
                    SizedBox(width: 10),
                    Text('发起群聊'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'join_group',
                child: Row(
                  children: [
                    Icon(Icons.vpn_key_outlined, size: 20),
                    SizedBox(width: 10),
                    Text('推荐码入群'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'friend_code',
                child: Row(
                  children: [
                    Icon(Icons.badge_outlined, size: 20),
                    SizedBox(width: 10),
                    Text('邀请码联系'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'scan',
                child: Row(
                  children: [
                    Icon(Icons.qr_code_scanner, size: 20),
                    SizedBox(width: 10),
                    Text('扫一扫'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _reload(silent: true),
        child: Builder(
          builder: (context) {
            if (_initialLoading && _threads.isEmpty) {
              return ListView(children: const [SizedBox(height: 200), Center(child: CircularProgressIndicator())]);
            }
            if (_loadError != null && _threads.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 80),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('加载失败：$_loadError', style: const TextStyle(color: Colors.redAccent)),
                  ),
                ],
              );
            }
            final list = _threads;
            // 过滤已删除
            final visible = <Map<String, dynamic>>[];
            for (final it in list) {
              final type = it['type'] as String? ?? '';
              final key = type == 'PRIVATE' ? 'P:${it['peerUserId']}' : 'G:${it['groupId']}';
              if (_deleted.contains(key)) continue;
              visible.add(it);
            }

            // 置顶排序：置顶在前，其余保持后端排序（lastTime desc）
            visible.sort((a, b) {
              final ta = a['type'] as String? ?? '';
              final tb = b['type'] as String? ?? '';
              final ka = ta == 'PRIVATE' ? 'P:${a['peerUserId']}' : 'G:${a['groupId']}';
              final kb = tb == 'PRIVATE' ? 'P:${b['peerUserId']}' : 'G:${b['groupId']}';
              final pa = _pinned.contains(ka);
              final pb = _pinned.contains(kb);
              if (pa == pb) return 0;
              return pa ? -1 : 1;
            });

            if (visible.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text('暂无聊天记录\n点击右上角 + 添加好友或发起群聊', textAlign: TextAlign.center)),
                ],
              );
            }
            return ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: visible.length,
              separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
              itemBuilder: (context, i) {
                final m = visible[i];
                final type = m['type'] as String? ?? '';
                final threadKey = type == 'PRIVATE'
                    ? 'P:${m['peerUserId']}'
                    : 'G:${m['groupId']}';
                final hasUnread = UnreadStore.hasUnread(threadKey);
                final title = type == 'PRIVATE'
                    ? (m['peerNickname'] as String? ?? '用户')
                    : (m['groupName'] as String? ?? '群聊');
                final sub = (m['lastContent'] as String?) ?? '';
                final lastTimeText = _formatThreadTime(m['lastTime']?.toString());
                final avatarUrl = type == 'PRIVATE' ? (m['peerAvatarUrl'] as String?) : (m['groupAvatarUrl'] as String?);
                final avatar = AvatarUtils.providerFromUrl(avatarUrl);
                return Slidable(
                  key: ValueKey('thread:$threadKey'),
                  endActionPane: ActionPane(
                    motion: const DrawerMotion(),
                    extentRatio: 0.42,
                    children: [
                      SlidableAction(
                        onPressed: (_) async {
                          await ThreadStore.togglePin(threadKey);
                          await _loadThreadLocalState();
                          _reload(silent: true);
                        },
                        backgroundColor: const Color(0xFFF4D58D),
                        foregroundColor: const Color(0xFF6B4F1D),
                        label: _pinned.contains(threadKey) ? '取消置顶' : '置顶',
                      ),
                      SlidableAction(
                        onPressed: (_) async {
                          await ThreadStore.markDeleted(threadKey);
                          UnreadStore.setUnread(threadKey, false);
                          await _loadThreadLocalState();
                          _reload(silent: true);
                        },
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        label: '删除',
                      ),
                    ],
                  ),
                  child: ListTile(
                    tileColor: _pinned.contains(threadKey) ? const Color(0xFFFFF9E6) : null,
                    leading: CircleAvatar(
                      backgroundColor: Colors.grey.shade200,
                      backgroundImage: avatar,
                      child: avatar == null
                          ? Icon(type == 'PRIVATE' ? Icons.person : Icons.groups, color: Colors.black54)
                          : null,
                    ),
                    title: Row(
                      children: [
                        if (_pinned.contains(threadKey))
                          const Padding(
                            padding: EdgeInsets.only(right: 6),
                            child: Icon(Icons.push_pin, size: 16, color: Colors.orange),
                          ),
                        Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ],
                    ),
                    subtitle: Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: SizedBox(
                      width: 64,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (lastTimeText.isNotEmpty)
                            Text(
                              lastTimeText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, color: Color(0xFF9CA3AF)),
                            ),
                          if (hasUnread) ...[
                            const SizedBox(height: 6),
                            _UnreadBadge(count: UnreadStore.unreadCount(threadKey)),
                          ],
                        ],
                      ),
                    ),
                    onTap: () async {
                      WsClient.instance.setActiveThread(threadKey);
                      await UnreadStore.markReadNow(threadKey);
                      if (type == 'PRIVATE') {
                        final id = (m['peerUserId'] as num).toInt();
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ChatPrivatePage(peerUserId: id, title: title)),
                        );
                      } else {
                        final gid = (m['groupId'] as num).toInt();
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ChatGroupPage(groupId: gid, title: title)),
                        );
                      }
                      WsClient.instance.setActiveThread(null);
                      await _reload(silent: true);
                    },
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _joinGroupByCodeDialog() async {
    final codeCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('输入推荐码'),
        content: TextField(
          controller: codeCtrl,
          decoration: const InputDecoration(hintText: '群主分享的推荐码'),
          textCapitalization: TextCapitalization.characters,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('加入')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ApiClient.instance.post('/api/groups/join', {'inviteCode': codeCtrl.text.trim()});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已加入群聊')));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _friendCodeDialog() async {
    String myCode = '';
    try {
      myCode = (await ApiClient.instance.get('/api/friends/my-code')).toString();
    } catch (_) {}
    if (!mounted) return;
    final codeCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('邀请码联系'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (myCode.isNotEmpty) ...[
              Text('我的邀请码：$myCode'),
              const SizedBox(height: 8),
              Center(
                child: QrImageView(
                  data: 'FRIEND:$myCode',
                  version: QrVersions.auto,
                  size: 140,
                ),
              ),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(hintText: '输入对方邀请码，例如 F12'),
              textCapitalization: TextCapitalization.characters,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('发送申请')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ApiClient.instance.post('/api/friends/request-by-code', {'code': codeCtrl.text.trim()});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已发送好友申请')));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _scanByCamera() async {
    final raw = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const ScanPage()),
    );
    if (!mounted || raw == null || raw.trim().isEmpty) return;
    await _handleScanResult(raw.trim());
  }

  Future<void> _scanDialogFallback() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('手动输入扫码结果'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'GROUP:ABCD1234 / FRIEND:F12'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('确定')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final raw = ctrl.text.trim();
    if (raw.isEmpty) return;
    await _handleScanResult(raw);
  }

  Future<void> _handleScanResult(String raw) async {
    if (raw.isEmpty) return;
    try {
      await ScanUtil.handleScan(context, raw);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('扫码失败：$e')));
      await _scanDialogFallback();
    }
  }
}

class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final txt = count > 99 ? '99+' : '$count';
    return Container(
      constraints: const BoxConstraints(minWidth: 18),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(10)),
      child: Text(
        txt,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}
