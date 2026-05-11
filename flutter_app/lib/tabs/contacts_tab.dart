import 'package:flutter/material.dart';
import 'package:lpinyin/lpinyin.dart';

import '../api_client.dart';
import '../avatar_utils.dart';
import '../chat_private_page.dart';
import '../friend_requests_page.dart';
import '../groups_page.dart';
import '../suggest_friends_page.dart';

/// 通讯录：分组好友 + 右侧字母索引，风格贴近微信。
class ContactsTab extends StatefulWidget {
  const ContactsTab({super.key});

  @override
  State<ContactsTab> createState() => _ContactsTabState();
}

class _ContactsTabState extends State<ContactsTab> {
  static const List<String> _indexLetters = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M',
    'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z', '#',
  ];

  final ScrollController _sc = ScrollController();
  final TextEditingController _search = TextEditingController();

  List<Map<String, dynamic>> _all = [];
  bool _loading = true;
  final Map<String, GlobalKey> _sectionKeys = {};
  Map<String, List<Map<String, dynamic>>> _sections = {};

  @override
  void initState() {
    super.initState();
    _search.addListener(_onSearchChanged);
    _load();
  }

  void _onSearchChanged() => setState(() => _regroup());

  @override
  void dispose() {
    _search.removeListener(_onSearchChanged);
    _search.dispose();
    _sc.dispose();
    super.dispose();
  }

  String _displayName(Map<String, dynamic> m) {
    final n = m['nickname']?.toString().trim() ?? '';
    if (n.isNotEmpty) return n;
    return m['username']?.toString() ?? '';
  }

  String _sectionLetter(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return '#';
    final first = s.characters.first;
    if (RegExp(r'^[A-Za-z]$').hasMatch(first)) return first.toUpperCase();
    if (RegExp(r'^[0-9]').hasMatch(first)) return '#';
    if (RegExp(r'[\u4e00-\u9fff]').hasMatch(first)) {
      final py = PinyinHelper.getPinyinE(
        first,
        separator: '',
        defPinyin: '#',
        format: PinyinFormat.WITHOUT_TONE,
      );
      if (py.isNotEmpty && py != '#') {
        final c = py[0].toUpperCase();
        if (RegExp(r'^[A-Z]$').hasMatch(c)) return c;
      }
    }
    return '#';
  }

  /// 用于组内排序：全串转拼音（汉字）+ 小写
  String _pinyinSortKey(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return '';
    final buf = StringBuffer();
    for (final ch in s.characters) {
      if (RegExp(r'^[A-Za-z0-9]$').hasMatch(ch)) {
        buf.write(ch.toLowerCase());
      } else if (RegExp(r'[\u4e00-\u9fff]').hasMatch(ch)) {
        buf.write(PinyinHelper.getPinyinE(
          ch,
          separator: '',
          defPinyin: ch,
          format: PinyinFormat.WITHOUT_TONE,
        ).toLowerCase());
      } else {
        buf.write(ch);
      }
    }
    return buf.toString();
  }

  List<Map<String, dynamic>> _filteredFriends() {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return List<Map<String, dynamic>>.from(_all);
    return _all.where((m) {
      final n = _displayName(m).toLowerCase();
      final u = (m['username']?.toString() ?? '').toLowerCase();
      final py = _pinyinSortKey(_displayName(m));
      return n.contains(q) || u.contains(q) || py.contains(q);
    }).toList();
  }

  void _regroup() {
    final filtered = _filteredFriends();
    final map = <String, List<Map<String, dynamic>>>{};
    for (final m in filtered) {
      final letter = _sectionLetter(_displayName(m));
      map.putIfAbsent(letter, () => []).add(m);
    }
    for (final L in map.keys.toList()) {
      map[L]!.sort((a, b) => _pinyinSortKey(_displayName(a)).compareTo(_pinyinSortKey(_displayName(b))));
    }
    _sections = map;
    for (final k in _sectionKeys.keys.toList()) {
      if (!_sections.containsKey(k)) {
        _sectionKeys.remove(k);
      }
    }
    for (final k in _sections.keys) {
      _sectionKeys.putIfAbsent(k, GlobalKey.new);
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await ApiClient.instance.get('/api/friends') as List<dynamic>;
      final out = <Map<String, dynamic>>[];
      for (final it in data) {
        if (it is Map<String, dynamic>) {
          out.add(it);
        } else if (it is Map) {
          out.add(Map<String, dynamic>.from(it));
        }
      }
      if (!mounted) return;
      setState(() {
        _all = out;
        _regroup();
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text('好友列表加载失败')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<String> _sortedSectionKeys() {
    final keys = _sections.keys.toList();
    keys.sort((a, b) {
      if (a == '#') return 1;
      if (b == '#') return -1;
      return a.compareTo(b);
    });
    return keys;
  }

  Future<void> _jumpToLetter(String letter) async {
    final ctx = _sectionKeys[letter]?.currentContext;
    if (ctx == null) return;
    await Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      alignment: 0.05,
      alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
    );
  }

  Widget _searchBar() {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFEDEDED),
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
              decoration: const InputDecoration.collapsed(hintText: '搜索'),
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _whiteBlock({required List<Widget> children}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(children: children),
    );
  }

  Widget _functionTile({
    required IconData icon,
    required Color iconBg,
    required String title,
    required VoidCallback onTap,
    bool showDivider = true,
    bool indentDivider = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(icon, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(title, style: const TextStyle(fontSize: 17, color: Color(0xFF111111))),
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Divider(height: 1, indent: indentDivider ? 68 : 0, color: const Color(0xFFE7E7E7)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final keys = _sortedSectionKeys();
    return Scaffold(
      backgroundColor: const Color(0xFFEDEDED),
      appBar: AppBar(
        title: const Text('通讯录'),
        actions: [
          IconButton(
            tooltip: '添加好友',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const SuggestFriendsPage()),
              ).then((_) => _load());
            },
            icon: const Icon(Icons.person_add_alt_1_outlined),
          ),
        ],
      ),
      body: _loading && _all.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                RefreshIndicator(
                  onRefresh: _load,
                  child: CustomScrollView(
                    controller: _sc,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                          child: _searchBar(),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: _whiteBlock(
                          children: [
                            _functionTile(
                              icon: Icons.person_add_alt_1,
                              iconBg: const Color(0xFFE9952F),
                              title: '新的朋友',
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(builder: (_) => const FriendRequestsPage()),
                                ).then((_) => _load());
                              },
                              indentDivider: true,
                            ),
                            _functionTile(
                              icon: Icons.groups_2_rounded,
                              iconBg: const Color(0xFF58BE6A),
                              title: '群聊',
                              showDivider: false,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(builder: (_) => const GroupsPage()),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 10)),
                      for (final letter in keys) ...[
                        SliverToBoxAdapter(
                          child: Padding(
                            key: _sectionKeys[letter],
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                            child: Text(
                              letter,
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: _whiteBlock(
                            children: _buildFriendRows(_sections[letter] ?? const []),
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 8)),
                      ],
                      const SliverToBoxAdapter(child: SizedBox(height: 24)),
                    ],
                  ),
                ),
                Positioned(
                  right: 2,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.35),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: _indexLetters.map((ch) {
                          final has = _sections.containsKey(ch);
                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _jumpToLetter(ch),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 1.5),
                              child: Text(
                                ch,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: has ? const Color(0xFF566B93) : const Color(0x55AAAAAA),
                                  height: 1,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  List<Widget> _buildFriendRows(List<Map<String, dynamic>> list) {
    final rows = <Widget>[];
    for (int i = 0; i < list.length; i++) {
      final m = list[i];
      final name = _displayName(m);
      final id = (m['id'] as num?)?.toInt();
      final avatarUrl = m['avatarUrl'] as String?;
      final provider = AvatarUtils.providerFromUrl(avatarUrl);

      rows.add(
        InkWell(
          onTap: id == null
              ? null
              : () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => ChatPrivatePage(peerUserId: id, title: name),
                    ),
                  );
                },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    width: 44,
                    height: 44,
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
                  child: Text(name, style: const TextStyle(fontSize: 17, color: Color(0xFF111111))),
                ),
              ],
            ),
          ),
        ),
      );
      if (i < list.length - 1) {
        rows.add(const Divider(height: 1, indent: 72, color: Color(0xFFE7E7E7)));
      }
    }
    return rows;
  }
}
