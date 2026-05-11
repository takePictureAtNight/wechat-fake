import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../admin_groups_page.dart';
import '../api_client.dart';
import '../avatar_utils.dart';
import '../friend_requests_page.dart';
import '../groups_page.dart';
import '../session_store.dart';
import '../suggest_friends_page.dart';

class MeTab extends StatefulWidget {
  const MeTab({super.key, required this.onLogout});

  final Future<void> Function() onLogout;

  @override
  State<MeTab> createState() => _MeTabState();
}

class _MeTabState extends State<MeTab> {
  Map<String, dynamic>? _profile;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final local = await SessionStore.loadProfile();
    setState(() => _profile = local);
    try {
      final me = await ApiClient.instance.get('/api/me') as Map<String, dynamic>;
      final u = me['user'] as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _profile = {
          ...?_profile,
          'nickname': u['nickname'],
          'username': u['username'],
          'role': me['role'],
          'avatarUrl': me['avatarUrl'],
        };
      });
    } catch (_) {}
  }

  Future<void> _pickAndSaveAvatar() async {
    final file = await AvatarUtils.pickAvatarFile();
    if (file == null) return;
    try {
      final avatarUrl = await ApiClient.instance.uploadImage(file);
      await ApiClient.instance.put('/api/me/profile', {'avatarUrl': avatarUrl});
      if (!mounted) return;
      setState(() {
        _profile = {...?_profile, 'avatarUrl': avatarUrl};
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('头像已更新')));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final nick = _profile?['nickname']?.toString() ?? '';
    final user = _profile?['username']?.toString() ?? '';
    final role = _profile?['role']?.toString() ?? 'USER';
    final avatarUrl = _profile?['avatarUrl']?.toString();
    final avatarProvider = AvatarUtils.providerFromUrl(avatarUrl);
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F6),
      body: ListView(
        children: [
          const SizedBox(height: 36),
          _profileHeader(
            context: context,
            nick: nick,
            user: user,
            avatarProvider: avatarProvider,
            onTapAvatar: _pickAndSaveAvatar,
          ),
          const SizedBox(height: 14),
          _group([
            _wxItem(
              icon: Icons.group_outlined,
              iconColor: const Color(0xFF57A5FF),
              title: '我的群聊',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GroupsPage())),
            ),
          ]),
          const SizedBox(height: 14),
          _group([
            _wxItem(
              icon: Icons.person_add_alt_1_outlined,
              iconColor: const Color(0xFF2DBE60),
              title: '添加好友（同群）',
              onTap: () =>
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const SuggestFriendsPage())),
            ),
          ]),
          const SizedBox(height: 14),
          _group([
            _wxItem(
              icon: Icons.mail_outline,
              iconColor: const Color(0xFFFFB020),
              title: '好友申请',
              onTap: () =>
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const FriendRequestsPage())),
            ),
          ]),
          const SizedBox(height: 14),
          _group([
            _wxItem(
              icon: Icons.vpn_key_outlined,
              iconColor: const Color(0xFF6C7BFF),
              title: '推荐码入群',
              onTap: () => _joinDialog(context),
            ),
          ]),
          if (role == 'ADMIN') ...[
            const SizedBox(height: 14),
            _group([
              _wxItem(
                icon: Icons.admin_panel_settings_outlined,
                iconColor: const Color(0xFF7B61FF),
                title: '系统管理 · 群聊',
                onTap: () =>
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminGroupsPage())),
              ),
            ]),
          ],
          const SizedBox(height: 14),
          _group([
            _wxItem(
              icon: Icons.logout,
              iconColor: Colors.redAccent,
              title: '退出登录',
              onTap: () async => widget.onLogout(),
            ),
          ]),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _showMyQr(BuildContext context) async {
    String myCode = '';
    try {
      myCode = (await ApiClient.instance.get('/api/friends/my-code')).toString();
    } catch (_) {}
    if (!context.mounted) return;
    final payload = myCode.isNotEmpty ? 'FRIEND:$myCode' : '';
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final maxH = MediaQuery.sizeOf(ctx).height * 0.72;
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 320, maxHeight: maxH),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('我的二维码', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 12),
                    if (myCode.isEmpty)
                      const Text('暂时无法获取邀请码')
                    else ...[
                      const Text(
                        '请对方使用微信「扫一扫」对准本码；也可在本 App「消息」页使用扫一扫，将自动向对方发送好友申请。',
                        style: TextStyle(fontSize: 14, color: Colors.black87, height: 1.35),
                      ),
                      const SizedBox(height: 14),
                      Center(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(16),
                          child: QrImageView(
                            data: payload,
                            version: QrVersions.auto,
                            size: 220,
                            backgroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SelectableText(
                        '邀请码：$myCode',
                        style: TextStyle(
                          fontSize: 15,
                          color: Colors.grey.shade800,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      SelectableText(
                        payload,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('关闭')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _profileHeader({
    required BuildContext context,
    required String nick,
    required String user,
    required ImageProvider? avatarProvider,
    required VoidCallback onTapAvatar,
  }) {
    return Container(
      color: const Color(0xFFF6F6F6),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onTapAvatar,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(3),
              child: CircleAvatar(
                radius: 38,
                backgroundColor: Colors.grey.shade200,
                backgroundImage: avatarProvider,
                child: avatarProvider == null ? const Icon(Icons.person, size: 34, color: Colors.black45) : null,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nick.isEmpty ? '我' : nick,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text('微信号：$user', style: const TextStyle(fontSize: 14, color: Colors.black54)),
              ],
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _showMyQr(context),
            child: const Column(
              children: [
                Icon(Icons.qr_code_2, color: Colors.black54),
                SizedBox(height: 6),
                Icon(Icons.chevron_right, color: Colors.black38),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _group(List<Widget> children) {
    return Column(
      children: [
        for (int i = 0; i < children.length; i++) ...[
          Container(color: Colors.white, child: children[i]),
          if (i != children.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _wxItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required VoidCallback onTap,
    String? rightText,
    bool showDot = false,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Icon(icon, color: iconColor),
      title: Text(title, style: const TextStyle(fontSize: 17, color: Colors.black87)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (rightText != null && rightText.isNotEmpty)
            Text(rightText, style: const TextStyle(fontSize: 12, color: Colors.black45)),
          if (showDot) ...[
            const SizedBox(width: 6),
            Container(width: 6, height: 6, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)),
          ],
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right, color: Colors.black38),
        ],
      ),
      onTap: onTap,
    );
  }

  Future<void> _joinDialog(BuildContext context) async {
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
    if (ok != true || !context.mounted) return;
    try {
      await ApiClient.instance.post('/api/groups/join', {'inviteCode': codeCtrl.text.trim()});
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已加入群聊')));
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}
