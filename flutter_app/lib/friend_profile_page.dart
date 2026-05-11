import 'package:flutter/material.dart';

import 'api_client.dart';
import 'avatar_utils.dart';
import 'session_store.dart';

class FriendProfilePage extends StatefulWidget {
  const FriendProfilePage({super.key, required this.userId});

  final int userId;

  @override
  State<FriendProfilePage> createState() => _FriendProfilePageState();
}

class _FriendProfilePageState extends State<FriendProfilePage> {
  Map<String, dynamic>? _profile;
  bool _loading = true;
  bool _adding = false;
  bool _requestSent = false;
  int? _selfId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final me = await SessionStore.loadProfile();
      _selfId = me?['userId'] as int?;
      final p = await ApiClient.instance.get('/api/friends/profile/${widget.userId}') as Map<String, dynamic>;
      if (!mounted) return;
      setState(() => _profile = p);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addFriend() async {
    if (_adding) return;
    setState(() => _adding = true);
    try {
      await ApiClient.instance.post('/api/friends/request/${widget.userId}');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已发送好友申请')));
      setState(() => _requestSent = true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    final nick = p?['nickname']?.toString() ?? '';
    final username = p?['username']?.toString() ?? '';
    final avatar = AvatarUtils.providerFromUrl(p?['avatarUrl']?.toString());
    final isFriend = p?['friend'] == true;
    final isSelf = _selfId != null && _selfId == widget.userId;
    final btnDisabled = isFriend || _requestSent || _adding;
    String btnText = '添加到通讯录';
    if (isFriend) {
      btnText = '已添加到通讯录';
    } else if (_requestSent || _adding) {
      btnText = _adding ? '发送中...' : '已发送申请';
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F6),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        title: const Text(''),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: Colors.grey.shade200,
                        backgroundImage: avatar,
                        child: avatar == null ? const Icon(Icons.person, size: 34, color: Colors.black45) : null,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              nick.isEmpty ? username : nick,
                              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 6),
                            Text('微信号: $username', style: const TextStyle(fontSize: 14, color: Colors.black54)),
                            const SizedBox(height: 6),
                            const Text('地区：四川 成都', style: TextStyle(fontSize: 14, color: Colors.black54)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _cell('朋友资料', ''),
                _cell(
                  '签名',
                  'NEVER FAIL iN LOVE\nWiTH A PAiR OF KiNGS',
                ),
                const SizedBox(height: 10),
                _cell('朋友圈', ''),
                const SizedBox(height: 24),
                if (!isSelf)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              isFriend ? Colors.grey.shade300 : (_requestSent ? Colors.grey.shade200 : const Color(0xFFEAF0FF)),
                          foregroundColor: isFriend ? Colors.black54 : const Color(0xFF4F6FAE),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        ),
                        onPressed: btnDisabled ? null : _addFriend,
                        child: Text(btnText),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _cell(String left, String right) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          SizedBox(width: 84, child: Text(left, style: const TextStyle(fontSize: 17))),
          Expanded(
            child: right.isEmpty
                ? const SizedBox.shrink()
                : Text(right, style: const TextStyle(fontSize: 16), maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
          const Icon(Icons.chevron_right, color: Colors.black38),
        ],
      ),
    );
  }
}
