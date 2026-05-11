import 'package:flutter/material.dart';

import 'api_client.dart';
import 'avatar_utils.dart';
import 'suggest_friends_page.dart';

/// 「新的朋友」：微信风格列表，含头像与相对时间分组。
class FriendRequestsPage extends StatefulWidget {
  const FriendRequestsPage({super.key});

  @override
  State<FriendRequestsPage> createState() => _FriendRequestsPageState();
}

class _FriendRequestsPageState extends State<FriendRequestsPage> {
  Future<dynamic>? _future;
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _future = ApiClient.instance.get('/api/friends/requests/recent');
    });
  }

  String _displayNick(Map<String, dynamic> m) {
    final n = m['fromNickname']?.toString().trim() ?? '';
    if (n.isNotEmpty) return n;
    return m['fromUsername']?.toString() ?? '用户';
  }

  String _dayHeader(DateTime? dt) {
    if (dt == null) return '';
    final now = DateTime.now();
    final d = DateTime(dt.year, dt.month, dt.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(d).inDays;
    if (diff == 0) return '今天';
    if (diff == 1) return '昨天';
    if (diff == 2) return '前天';
    if (diff == 3) return '三天前';
    if (diff > 0 && diff < 7) return '$diff天前';
    return '${dt.month}月${dt.day}日';
  }

  DateTime? _parseTime(Map<String, dynamic> m) {
    final raw = m['createdAt'];
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString());
  }

  Future<void> _accept(int id) async {
    try {
      await ApiClient.instance.post('/api/friends/requests/$id/accept');
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _reject(int id) async {
    try {
      await ApiClient.instance.post('/api/friends/requests/$id/reject');
      _reload();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  List<Map<String, dynamic>> _filter(List<Map<String, dynamic>> list) {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return list;
    return list.where((m) {
      final nick = _displayNick(m).toLowerCase();
      final user = (m['fromUsername']?.toString() ?? '').toLowerCase();
      return nick.contains(q) || user.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEDEDED),
      appBar: AppBar(
        title: const Text('新的朋友'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const SuggestFriendsPage()),
              ).then((_) => _reload());
            },
            child: const Text('添加朋友', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
              ),
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Icon(Icons.search, size: 20, color: Colors.grey.shade600),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _search,
                      decoration: const InputDecoration.collapsed(hintText: '账号/手机号'),
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => _reload(),
              child: FutureBuilder<dynamic>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 80),
                        Center(child: Text('加载失败：${snap.error}')),
                      ],
                    );
                  }
                  final raw = <Map<String, dynamic>>[];
                  for (final it in (snap.data as List?) ?? const []) {
                    if (it is Map<String, dynamic>) {
                      raw.add(it);
                    } else if (it is Map) {
                      raw.add(Map<String, dynamic>.from(it));
                    }
                  }
                  raw.sort((a, b) {
                    final ta = _parseTime(a);
                    final tb = _parseTime(b);
                    if (ta == null && tb == null) return 0;
                    if (ta == null) return 1;
                    if (tb == null) return -1;
                    return tb.compareTo(ta);
                  });
                  final list = _filter(raw);
                  if (list.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 120),
                        Center(child: Text('暂无记录')),
                      ],
                    );
                  }
                  String? lastHeader;
                  return ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: list.length,
                    itemBuilder: (context, i) {
                      final m = list[i];
                      final t = _parseTime(m);
                      final header = _dayHeader(t);
                      final showHeader = header.isNotEmpty && header != lastHeader;
                      lastHeader = header;

                      final id = (m['id'] as num).toInt();
                      final nick = _displayNick(m);
                      final status = m['status']?.toString() ?? '';
                      final avatarUrl = m['fromAvatarUrl'] as String?;
                      final provider = AvatarUtils.providerFromUrl(avatarUrl);

                      Widget trailing;
                      if (status == 'PENDING') {
                        trailing = Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton(
                              onPressed: () => _reject(id),
                              child: const Text('拒绝', style: TextStyle(fontSize: 14)),
                            ),
                            const SizedBox(width: 4),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () => _accept(id),
                              child: const Text('接受', style: TextStyle(fontSize: 14)),
                            ),
                          ],
                        );
                      } else if (status == 'ACCEPTED') {
                        trailing = Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('已添加', style: TextStyle(fontSize: 15, color: Colors.grey.shade600)),
                            const SizedBox(width: 4),
                            Icon(Icons.north_east, size: 16, color: Colors.grey.shade500),
                          ],
                        );
                      } else {
                        trailing = Text('已拒绝', style: TextStyle(fontSize: 15, color: Colors.grey.shade600));
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (showHeader)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                              child: Text(
                                header,
                                style: TextStyle(fontSize: 14, color: Colors.grey.shade700, fontWeight: FontWeight.w500),
                              ),
                            ),
                          Container(
                            color: Colors.white,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: SizedBox(
                                      width: 50,
                                      height: 50,
                                      child: provider == null
                                          ? Container(
                                              color: Colors.grey.shade300,
                                              child: const Icon(Icons.person, color: Colors.black38),
                                            )
                                          : Image(image: provider, fit: BoxFit.cover),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          nick,
                                          style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF111111),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          status == 'PENDING'
                                              ? '请求添加你为好友'
                                              : '来自账号 ${m['fromUsername'] ?? ''}',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(fontSize: 14, color: Colors.grey.shade600, height: 1.25),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  trailing,
                                ],
                              ),
                            ),
                          ),
                          Divider(height: 1, indent: 74, color: Colors.grey.shade300),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
