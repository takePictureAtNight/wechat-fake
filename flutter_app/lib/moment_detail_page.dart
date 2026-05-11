import 'package:flutter/material.dart';

import 'api_client.dart';
import 'avatar_utils.dart';
import 'moment_urls.dart';

/// 朋友圈帖子详情（参考小红书：大图 + 正文 + 评论列表 + 底部输入与互动条）
class MomentDetailPage extends StatefulWidget {
  const MomentDetailPage({
    super.key,
    required this.momentId,
    required this.nick,
    required this.content,
    required this.avatarUrl,
    required this.imageUrls,
    required this.meta,
    this.canDelete = false,
    this.onDeleted,
    this.openCommentFocus = false,
    this.authorUserId = 0,
    this.viewerUserId,
  });

  final int momentId;
  /// 发帖人 userId；为 0 时不展示「加好友」
  final int authorUserId;
  /// 当前登录用户 id（来自列表缓存）；与 [authorUserId] 相同时为本人，不展示「加好友」
  final int? viewerUserId;
  final String nick;
  final String content;
  final String? avatarUrl;
  final List<String> imageUrls;
  final String meta;
  final bool canDelete;
  final VoidCallback? onDeleted;
  /// 从列表「评论」按钮进入时，请求键盘焦点
  final bool openCommentFocus;

  @override
  State<MomentDetailPage> createState() => _MomentDetailPageState();
}

class _MomentDetailPageState extends State<MomentDetailPage> {
  static const int _maxCommentLen = 500;

  final _commentCtrl = TextEditingController();
  final _commentFocus = FocusNode();

  bool _loadingActions = true;
  bool _liked = false;
  bool _collected = false;
  int _likeCount = 0;
  int _commentCount = 0;
  int _collectCount = 0;
  bool _likeBusy = false;
  bool _collectBusy = false;
  bool _addFriendBusy = false;
  bool _friendRequestSent = false;
  /// null：加载中；true：已是好友；false：非好友，可点「加好友」
  bool? _authorIsFriend;
  bool _authorProfileLoading = false;
  bool _authorProfileHidden = false;

  Future<dynamic>? _commentsFuture;
  bool _sending = false;

  Map<String, dynamic> _map(dynamic raw) {
    if (raw == null) return {};
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return {};
  }

  int _readInt(Map<String, dynamic> m, List<String> keys, int fb) {
    for (final k in keys) {
      final v = m[k];
      if (v is int) return v;
      if (v is num) return v.toInt();
    }
    return fb;
  }

  bool _readBool(Map<String, dynamic> m, List<String> keys, bool fb) {
    for (final k in keys) {
      final v = m[k];
      if (v is bool) return v;
    }
    return fb;
  }

  @override
  void initState() {
    super.initState();
    _loadActions();
    _reloadComments();
    if (_showAddFriend) {
      _loadAuthorProfile();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.openCommentFocus && mounted) {
        _commentFocus.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    _commentFocus.dispose();
    super.dispose();
  }

  Future<void> _loadActions() async {
    try {
      final raw = await ApiClient.instance.get('/api/moments/${widget.momentId}/actions');
      final data = _map(raw);
      if (!mounted) return;
      setState(() {
        _loadingActions = false;
        _likeCount = _readInt(data, ['likeCount', 'like_count'], 0);
        _commentCount = _readInt(data, ['commentCount', 'comment_count'], 0);
        _collectCount = _readInt(data, ['collectCount', 'collect_count'], 0);
        _liked = _readBool(data, ['likedByMe', 'liked_by_me'], false);
        _collected = _readBool(data, ['collectedByMe', 'collected_by_me'], false);
      });
    } catch (_) {
      if (mounted) setState(() => _loadingActions = false);
    }
  }

  void _mergeActions(dynamic raw) {
    final data = _map(raw);
    setState(() {
      _likeCount = _readInt(data, ['likeCount', 'like_count'], _likeCount);
      _commentCount = _readInt(data, ['commentCount', 'comment_count'], _commentCount);
      _collectCount = _readInt(data, ['collectCount', 'collect_count'], _collectCount);
      _liked = _readBool(data, ['likedByMe', 'liked_by_me'], _liked);
      _collected = _readBool(data, ['collectedByMe', 'collected_by_me'], _collected);
    });
  }

  void _reloadComments() {
    setState(() {
      _commentsFuture = ApiClient.instance.get('/api/moments/${widget.momentId}/comments');
    });
  }

  bool get _showAddFriend {
    final aid = widget.authorUserId;
    final vid = widget.viewerUserId;
    return aid > 0 && vid != null && aid != vid;
  }

  Future<void> _loadAuthorProfile() async {
    if (!_showAddFriend) return;
    setState(() {
      _authorProfileLoading = true;
      _authorProfileHidden = false;
      _authorIsFriend = null;
    });
    try {
      final raw = await ApiClient.instance.get('/api/friends/profile/${widget.authorUserId}');
      final data = _map(raw);
      if (!mounted) return;
      setState(() {
        _authorProfileLoading = false;
        _authorIsFriend = _readBool(data, ['friend', 'Friend'], false);
      });
    } on ApiException {
      if (!mounted) return;
      setState(() {
        _authorProfileLoading = false;
        _authorProfileHidden = true;
        _authorIsFriend = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _authorProfileLoading = false;
        _authorProfileHidden = true;
        _authorIsFriend = null;
      });
    }
  }

  String get _addFriendButtonLabel {
    if (_authorProfileLoading || _authorIsFriend == null) return '加载中…';
    if (_authorIsFriend == true) return '已是好友';
    if (_friendRequestSent) return '已申请';
    if (_addFriendBusy) return '发送中…';
    return '加好友';
  }

  bool get _addFriendButtonEnabled {
    if (_authorProfileLoading || _authorIsFriend == null) return false;
    if (_authorIsFriend == true) return false;
    if (_friendRequestSent || _addFriendBusy) return false;
    return true;
  }

  Future<void> _addFriend() async {
    if (!_showAddFriend ||
        _authorProfileHidden ||
        _authorProfileLoading ||
        _authorIsFriend != false ||
        _addFriendBusy ||
        _friendRequestSent) {
      return;
    }
    setState(() => _addFriendBusy = true);
    try {
      await ApiClient.instance.post('/api/friends/request/${widget.authorUserId}');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已发送好友申请')));
      setState(() => _friendRequestSent = true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _addFriendBusy = false);
    }
  }

  Future<void> _toggleLike() async {
    if (_likeBusy) return;
    final prevLiked = _liked;
    final prevC = _likeCount;
    setState(() {
      _likeBusy = true;
      _liked = !_liked;
      _likeCount = (_likeCount + (_liked ? 1 : -1)).clamp(0, 999999);
    });
    try {
      final raw = await ApiClient.instance.post('/api/moments/${widget.momentId}/like', <String, dynamic>{});
      if (!mounted) return;
      setState(() {
        _mergeActions(raw);
        _likeBusy = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _liked = prevLiked;
        _likeCount = prevC;
        _likeBusy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _liked = prevLiked;
        _likeCount = prevC;
        _likeBusy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _toggleCollect() async {
    if (_collectBusy) return;
    final prev = _collected;
    final prevN = _collectCount;
    setState(() {
      _collectBusy = true;
      _collected = !_collected;
      _collectCount = (_collectCount + (_collected ? 1 : -1)).clamp(0, 999999);
    });
    try {
      final raw = await ApiClient.instance.post('/api/moments/${widget.momentId}/collect', <String, dynamic>{});
      if (!mounted) return;
      setState(() {
        _mergeActions(raw);
        _collectBusy = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _collected = prev;
        _collectCount = prevN;
        _collectBusy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _collected = prev;
        _collectCount = prevN;
        _collectBusy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _sendComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    if (text.length > _maxCommentLen) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('评论最多 $_maxCommentLen 字')));
      return;
    }
    setState(() => _sending = true);
    try {
      await ApiClient.instance.post('/api/moments/${widget.momentId}/comments', {'content': text, 'parentId': null});
      if (!mounted) return;
      _commentCtrl.clear();
      _reloadComments();
      await _loadActions();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _openGallery(int index) {
    final urls = widget.imageUrls.map(momentMediaAbsoluteUrl).toList();
    if (urls.isEmpty) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _MomentGalleryPage(urls: urls, initialIndex: index.clamp(0, urls.length - 1)),
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除动态'),
        content: const Text('确定删除这条朋友圈吗？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('删除')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ApiClient.instance.delete('/api/moments/${widget.momentId}');
      if (!mounted) return;
      widget.onDeleted?.call();
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final avatarProvider = AvatarUtils.providerFromUrl(widget.avatarUrl);
    final images = widget.imageUrls;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _DetailHeader(
            nick: widget.nick,
            avatarProvider: avatarProvider,
            canDelete: widget.canDelete,
            showAddFriend: _showAddFriend && !_authorProfileHidden,
            addFriendLabel: _addFriendButtonLabel,
            addFriendEnabled: _addFriendButtonEnabled,
            onAddFriend: _addFriend,
            onBack: () => Navigator.of(context).pop(),
            onMore: widget.canDelete ? _confirmDelete : null,
          ),
          Expanded(
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (images.isNotEmpty)
                  SliverToBoxAdapter(
                    child: GestureDetector(
                      onTap: () => _openGallery(0),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Image.network(
                          momentMediaAbsoluteUrl(images.first),
                          fit: BoxFit.cover,
                          width: double.infinity,
                          errorBuilder: (_, __, ___) => Container(
                            color: const Color(0xFFF3F4F6),
                            alignment: Alignment.center,
                            child: const Icon(Icons.image_outlined, size: 48, color: Colors.black26),
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  SliverToBoxAdapter(
                    child: Container(
                      height: 200,
                      color: const Color(0xFFF6F5FA),
                      alignment: Alignment.center,
                      child: const Icon(Icons.image_outlined, size: 56, color: Colors.black26),
                    ),
                  ),
                if (images.length > 1)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: List.generate(images.length - 1, (i) {
                          final idx = i + 1;
                          return GestureDetector(
                            onTap: () => _openGallery(idx),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                momentMediaAbsoluteUrl(images[idx]),
                                width: 96,
                                height: 96,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 96,
                                  height: 96,
                                  color: const Color(0xFFF3F4F6),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.content.trim().isNotEmpty)
                          Text(
                            widget.content,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.45, color: Color(0xFF111827)),
                          ),
                        const SizedBox(height: 12),
                        Text(
                          widget.meta,
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Row(
                      children: [
                        Text('评论 · $_commentCount', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                        if (_loadingActions) ...[
                          const SizedBox(width: 8),
                          const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                        ],
                      ],
                    ),
                  ),
                ),
                FutureBuilder<dynamic>(
                  future: _commentsFuture,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const SliverToBoxAdapter(
                        child: Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
                      );
                    }
                    if (snap.hasError) {
                      return SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Center(child: Text('评论加载失败：${snap.error}')),
                        ),
                      );
                    }
                    final raw = snap.data;
                    final list = raw is List ? raw : const <dynamic>[];
                    if (list.isEmpty) {
                      return const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(16, 0, 16, 24),
                          child: Text('还没有评论，来说两句～', style: TextStyle(color: Colors.black45)),
                        ),
                      );
                    }
                    return SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, i) {
                          final m = list[i] as Map<String, dynamic>;
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFFE5E7EB),
                              backgroundImage: AvatarUtils.providerFromUrl(m['avatarUrl'] as String?),
                              child: AvatarUtils.providerFromUrl(m['avatarUrl'] as String?) == null ? const Icon(Icons.person, size: 18) : null,
                            ),
                            title: Text(m['nickname'] as String? ?? '', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(m['content'] as String? ?? '', style: const TextStyle(fontSize: 14, color: Color(0xFF374151))),
                            ),
                          );
                        },
                        childCount: list.length,
                      ),
                    );
                  },
                ),
                SliverToBoxAdapter(child: SizedBox(height: 88 + bottomInset)),
              ],
            ),
          ),
          _DetailBottomBar(
            commentCtrl: _commentCtrl,
            commentFocus: _commentFocus,
            bottomInset: bottomInset,
            likeCount: _likeCount,
            collectCount: _collectCount,
            commentCount: _commentCount,
            liked: _liked,
            collected: _collected,
            likeBusy: _likeBusy,
            collectBusy: _collectBusy,
            sending: _sending,
            onLike: _toggleLike,
            onCollect: _toggleCollect,
            onCommentTap: () => _commentFocus.requestFocus(),
            onSend: _sendComment,
          ),
        ],
      ),
    );
  }
}

class _DetailHeader extends StatelessWidget {
  const _DetailHeader({
    required this.nick,
    required this.avatarProvider,
    required this.onBack,
    required this.showAddFriend,
    required this.addFriendLabel,
    required this.addFriendEnabled,
    required this.onAddFriend,
    this.onMore,
    this.canDelete = false,
  });

  final String nick;
  final ImageProvider? avatarProvider;
  final VoidCallback onBack;
  final VoidCallback? onMore;
  final bool canDelete;
  final bool showAddFriend;
  final String addFriendLabel;
  final bool addFriendEnabled;
  final VoidCallback onAddFriend;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    const green = Color(0xFF07C160);
    return Container(
      padding: EdgeInsets.fromLTRB(4, top + 4, 8, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          IconButton(icon: const Icon(Icons.arrow_back_ios_new, size: 20), onPressed: onBack),
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFFE5E7EB),
            backgroundImage: avatarProvider,
            child: avatarProvider == null ? const Icon(Icons.person, size: 20, color: Colors.black45) : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              nick,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          if (showAddFriend)
            OutlinedButton(
              onPressed: addFriendEnabled ? onAddFriend : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: green,
                disabledForegroundColor: Colors.black38,
                side: BorderSide(color: addFriendEnabled ? green : Colors.black26),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(addFriendLabel, style: const TextStyle(fontSize: 13)),
            ),
          if (canDelete && onMore != null)
            IconButton(icon: const Icon(Icons.more_horiz), onPressed: onMore),
        ],
      ),
    );
  }
}

class _DetailBottomBar extends StatelessWidget {
  const _DetailBottomBar({
    required this.commentCtrl,
    required this.commentFocus,
    required this.bottomInset,
    required this.likeCount,
    required this.collectCount,
    required this.commentCount,
    required this.liked,
    required this.collected,
    required this.likeBusy,
    required this.collectBusy,
    required this.sending,
    required this.onLike,
    required this.onCollect,
    required this.onCommentTap,
    required this.onSend,
  });

  final TextEditingController commentCtrl;
  final FocusNode commentFocus;
  final double bottomInset;
  final int likeCount;
  final int collectCount;
  final int commentCount;
  final bool liked;
  final bool collected;
  final bool likeBusy;
  final bool collectBusy;
  final bool sending;
  final VoidCallback onLike;
  final VoidCallback onCollect;
  final VoidCallback onCommentTap;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 12,
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(10, 10, 10, 10 + bottomInset),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: onCommentTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 18, color: Colors.grey.shade600),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: commentCtrl,
                            focusNode: commentFocus,
                            maxLength: 500,
                            maxLines: 3,
                            minLines: 1,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => onSend(),
                            decoration: const InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              hintText: '说点什么...',
                              counterText: '',
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _BarIcon(
                icon: liked ? Icons.favorite : Icons.favorite_border,
                count: likeCount,
                active: liked,
                busy: likeBusy,
                onTap: onLike,
                activeColor: const Color(0xFFFF2442),
              ),
              _BarIcon(
                icon: collected ? Icons.star : Icons.star_border,
                count: collectCount,
                active: collected,
                busy: collectBusy,
                onTap: onCollect,
                activeColor: const Color(0xFFFFB800),
              ),
              _BarIcon(
                icon: Icons.chat_bubble_outline,
                count: commentCount,
                active: false,
                busy: false,
                onTap: onCommentTap,
                activeColor: const Color(0xFF111827),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarIcon extends StatelessWidget {
  const _BarIcon({
    required this.icon,
    required this.count,
    required this.active,
    required this.busy,
    required this.onTap,
    required this.activeColor,
  });

  final IconData icon;
  final int count;
  final bool active;
  final bool busy;
  final VoidCallback onTap;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: busy ? null : onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (busy)
              const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
            else
              Icon(icon, size: 24, color: active ? activeColor : Colors.black54),
            const SizedBox(height: 2),
            Text(
              '$count',
              style: TextStyle(fontSize: 11, color: active ? activeColor : Colors.black54, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

/// 与列表页一致的看图（内联避免循环 import moments_tab）
class _MomentGalleryPage extends StatefulWidget {
  const _MomentGalleryPage({required this.urls, required this.initialIndex});

  final List<String> urls;
  final int initialIndex;

  @override
  State<_MomentGalleryPage> createState() => _MomentGalleryPageState();
}

class _MomentGalleryPageState extends State<_MomentGalleryPage> {
  late final PageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.urls.length,
        itemBuilder: (ctx, i) {
          final url = widget.urls[i];
          return InteractiveViewer(
            minScale: 0.5,
            maxScale: 5,
            child: Center(
              child: Image.network(
                url,
                fit: BoxFit.contain,
                loadingBuilder: (ctx, child, prog) {
                  if (prog == null) return child;
                  return SizedBox(
                    height: 200,
                    child: Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        value: prog.expectedTotalBytes != null ? prog.cumulativeBytesLoaded / prog.expectedTotalBytes! : null,
                      ),
                    ),
                  );
                },
                errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined, color: Colors.white54, size: 48),
              ),
            ),
          );
        },
      ),
    );
  }
}
