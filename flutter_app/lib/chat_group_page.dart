import 'package:flutter/material.dart';

import 'api_client.dart';
import 'avatar_utils.dart';
import 'friend_profile_page.dart';
import 'group_detail_page.dart';
import 'session_store.dart';
import 'unread_store.dart';
import 'ws_client.dart';

class ChatGroupPage extends StatefulWidget {
  const ChatGroupPage({super.key, required this.groupId, required this.title});

  final int groupId;
  final String title;

  @override
  State<ChatGroupPage> createState() => _ChatGroupPageState();
}

class _ChatGroupPageState extends State<ChatGroupPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  List<dynamic> _msgs = [];
  int? _selfId;
  String? _selfNick;
  String? _selfAvatarUrl;
  bool _loading = true;
  void Function()? _unsub;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  @override
  void dispose() {
    _unsub?.call();
    WsClient.instance.setActiveThread(null);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  void _stripOnePendingSelf(String content) {
    final idx = _msgs.indexWhere((e) {
      if (e is! Map) return false;
      final m = Map<String, dynamic>.from(e);
      return m['localKey'] != null &&
          m['pending'] == true &&
          (m['senderId'] as num?)?.toInt() == _selfId &&
          (m['content'] as String?) == content;
    });
    if (idx >= 0) {
      _msgs.removeAt(idx);
    }
  }

  Future<void> _boot() async {
    final p = await SessionStore.loadProfile();
    _selfId = p?['userId'] as int?;
    _selfNick = p?['nickname']?.toString();
    try {
      final me = await ApiClient.instance.get('/api/me') as Map<String, dynamic>;
      final u = me['user'] as Map<String, dynamic>;
      _selfNick = u['nickname']?.toString() ?? _selfNick;
      _selfAvatarUrl = me['avatarUrl']?.toString();
    } catch (_) {}
    await _load();
    final threadKey = 'G:${widget.groupId}';
    WsClient.instance.setActiveThread(threadKey);
    await UnreadStore.markReadNow(threadKey);
    await WsClient.instance.ensureConnected();
    _unsub?.call();
    _unsub = WsClient.instance.subscribeGroup(widget.groupId, (msg) async {
      final mid = (msg['id'] as num?)?.toInt();
      final sid = (msg['senderId'] as num?)?.toInt();
      final content = msg['content'] as String?;
      if (sid == _selfId && content != null && mid != null) {
        if (mounted) {
          setState(() => _stripOnePendingSelf(content));
        }
      }
      if (mid != null) {
        for (final e in _msgs) {
          if (e is Map && (e['id'] as num?)?.toInt() == mid) return;
        }
      }
      if (!mounted) return;
      setState(() {
        _msgs.add(msg);
      });
      _scrollBottom();
      await UnreadStore.markReadNow(threadKey);
    });
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await ApiClient.instance.get('/api/chat/group/${widget.groupId}') as List<dynamic>;
      setState(() => _msgs = list);
      _scrollBottom();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send({String? resendLocalKey}) async {
    late String text;
    late String localKey;

    if (resendLocalKey != null) {
      final row = _msgs.cast<dynamic>().whereType<Map>().cast<Map<String, dynamic>>().firstWhere(
            (m) => m['localKey'] == resendLocalKey,
            orElse: () => {},
          );
      if (row.isEmpty) return;
      text = row['content'] as String? ?? '';
      if (text.isEmpty) return;
      localKey = resendLocalKey;
      setState(() {
        row['pending'] = true;
        row['failed'] = false;
      });
    } else {
      text = _input.text.trim();
      if (text.isEmpty) return;
      _input.clear();
      localKey = 'lk_${DateTime.now().microsecondsSinceEpoch}';
      setState(() {
        _msgs.add({
          'localKey': localKey,
          'pending': true,
          'failed': false,
          'senderId': _selfId,
          'content': text,
          'senderNickname': _selfNick,
          'senderAvatarUrl': _selfAvatarUrl,
        });
      });
      _scrollBottom();
    }

    try {
      final raw = await ApiClient.instance.post('/api/chat/group', {
        'groupId': widget.groupId,
        'content': text,
      }) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        final idx = _msgs.indexWhere((e) => e is Map && e['localKey'] == localKey);
        if (idx >= 0) {
          final prev = Map<String, dynamic>.from(_msgs[idx] as Map);
          _msgs[idx] = {
            ...raw,
            'senderNickname': _selfNick ?? prev['senderNickname'],
            'senderAvatarUrl': _selfAvatarUrl ?? prev['senderAvatarUrl'],
            'pending': false,
            'failed': false,
          };
        }
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        final idx = _msgs.indexWhere((e) => e is Map && e['localKey'] == localKey);
        if (idx >= 0) {
          final prev = Map<String, dynamic>.from(_msgs[idx] as Map);
          _msgs[idx] = {...prev, 'pending': false, 'failed': true};
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEDEDED),
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_horiz),
            tooltip: '群聊详情',
            onPressed: () async {
              final left = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => GroupDetailPage(groupId: widget.groupId)),
              );
              if (!mounted) return;
              if (left == true) {
                Navigator.pop(context);
                return;
              }
              await _load();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                      itemCount: _msgs.length,
                      itemBuilder: (context, i) {
                        final m = Map<String, dynamic>.from(_msgs[i] as Map);
                        final sid = (m['senderId'] as num?)?.toInt() ?? 0;
                        final mine = sid == _selfId;
                        final content = m['content'] as String? ?? '';
                        final nick = m['senderNickname'] as String? ?? '';
                        final avatarUrl = m['senderAvatarUrl'] as String?;
                        final pending = m['pending'] == true;
                        final failed = m['failed'] == true;
                        final localKey = m['localKey'] as String?;
                        final avatar = AvatarUtils.providerFromUrl(
                          mine ? (_selfAvatarUrl ?? avatarUrl) : avatarUrl,
                        );

                        Widget bubble = Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(
                            color: mine ? const Color(0xFF95EC69) : Colors.white,
                            borderRadius: BorderRadius.circular(12).copyWith(
                              topRight: mine ? const Radius.circular(4) : null,
                              topLeft: mine ? null : const Radius.circular(4),
                            ),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 6, offset: const Offset(0, 2))],
                          ),
                          child: Text(content, style: const TextStyle(fontSize: 16, height: 1.25)),
                        );

                        if (pending) {
                          bubble = Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              bubble,
                              const SizedBox(width: 6),
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.grey.shade600),
                              ),
                            ],
                          );
                        } else if (failed && mine && localKey != null) {
                          bubble = Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GestureDetector(
                                onTap: () => _send(resendLocalKey: localKey),
                                child: const Icon(Icons.error_outline, color: Colors.redAccent, size: 22),
                              ),
                              const SizedBox(width: 6),
                              bubble,
                            ],
                          );
                        }

                        Widget avatarCircle = CircleAvatar(
                          radius: 18,
                          backgroundColor: Colors.grey.shade200,
                          backgroundImage: avatar,
                          child: avatar == null ? const Icon(Icons.person, size: 18, color: Colors.black45) : null,
                        );
                        if (!mine) {
                          avatarCircle = GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => FriendProfilePage(userId: sid)),
                              );
                            },
                            child: avatarCircle,
                          );
                        }

                        return Align(
                          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (!mine) ...[avatarCircle, const SizedBox(width: 10)],
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                    children: [
                                      if (!mine && nick.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(bottom: 4),
                                          child: Text(nick, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                                        ),
                                      bubble,
                                    ],
                                  ),
                                ),
                                if (mine) ...[
                                  const SizedBox(width: 10),
                                  avatarCircle,
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
          Container(
            color: const Color(0xFFF7F7F7),
            padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom > 0 ? 0 : 8),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _input,
                          decoration: const InputDecoration(
                            hintText: '发送消息',
                            border: InputBorder.none,
                            isDense: true,
                          ),
                          minLines: 1,
                          maxLines: 4,
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () => _send(),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFF07C160),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text('发送', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
