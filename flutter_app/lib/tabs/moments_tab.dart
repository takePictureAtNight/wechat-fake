import 'package:flutter/material.dart';

import '../api_client.dart';
import '../avatar_utils.dart';
import '../moment_detail_page.dart';
import '../moment_urls.dart';
import '../post_moment_page.dart';
import '../session_store.dart';

enum _MomentFeedMode { latest, liked }

Map<String, dynamic> _momentActionMap(dynamic raw) {
  if (raw == null) return {};
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) return Map<String, dynamic>.from(raw);
  return {};
}

int _momentReadInt(Map<String, dynamic> m, List<String> keys, int fallback) {
  for (final k in keys) {
    final v = m[k];
    if (v is int) return v;
    if (v is num) return v.toInt();
  }
  return fallback;
}

bool _momentReadBool(Map<String, dynamic> m, List<String> keys, bool fallback) {
  for (final k in keys) {
    final v = m[k];
    if (v is bool) return v;
  }
  return fallback;
}

class MomentsTab extends StatefulWidget {
  const MomentsTab({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  State<MomentsTab> createState() => _MomentsTabState();
}

class _MomentsTabState extends State<MomentsTab> {
  Future<dynamic>? _future;
  int? _selfId;
  _MomentFeedMode _mode = _MomentFeedMode.latest;

  @override
  void initState() {
    super.initState();
    _loadSelf();
    _reload();
  }

  Future<void> _loadSelf() async {
    final p = await SessionStore.loadProfile();
    if (!mounted) return;
    setState(() => _selfId = p?['userId'] as int?);
  }

  void _reload() {
    setState(() {
      _future = _mode == _MomentFeedMode.liked
          ? ApiClient.instance.get('/api/moments/feed/liked')
          : ApiClient.instance.get('/api/moments/feed');
    });
  }

  String _visLabel(String? v) {
    switch (v) {
      case 'ALL':
        return '好友可见';
      case 'SELF':
        return '仅自己';
      case 'GROUPS':
        return '部分群可见';
      default:
        return v ?? '';
    }
  }

  String _formatMomentTime(Object? raw) {
    if (raw == null) return '';
    var s = raw.toString().trim();
    if (s.isEmpty) return '';
    s = s.replaceFirst(RegExp(r'[Tt]'), ' ');
    final dot = s.indexOf('.');
    if (dot > 0) s = s.substring(0, dot);
    final plus = s.indexOf('+');
    if (plus > 10) s = s.substring(0, plus).trim();
    if (s.endsWith('Z')) s = s.substring(0, s.length - 1).trim();
    return s;
  }

  void _openMomentPhotos(BuildContext context, List<String> urls, int initialIndex) {
    if (urls.isEmpty) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _MomentGalleryPage(urls: urls, initialIndex: initialIndex.clamp(0, urls.length - 1)),
      ),
    );
  }

  void _setMode(_MomentFeedMode mode) {
    setState(() => _mode = mode);
    _reload();
  }

  Future<void> _openPostMoment(BuildContext context) async {
    await Navigator.push<void>(context, MaterialPageRoute<void>(builder: (_) => const PostMomentPage()));
    if (context.mounted) _reload();
  }

  Widget _buildFeedModeToggleRow(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: _FeedToggle(
              selected: _mode == _MomentFeedMode.latest,
              label: '最新',
              onTap: () => _setMode(_MomentFeedMode.latest),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _FeedToggle(
              selected: _mode == _MomentFeedMode.liked,
              label: '喜欢',
              onTap: () => _setMode(_MomentFeedMode.liked),
            ),
          ),
          if (!widget.showAppBar) ...[
            const SizedBox(width: 10),
            Tooltip(
              message: '发布动态',
              child: GestureDetector(
                onTap: () => _openPostMoment(context),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 14, offset: const Offset(0, 6)),
                    ],
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 11, horizontal: 14),
                    child: Icon(Icons.add, size: 20, color: Color(0xFF111827)),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: widget.showAppBar
          ? AppBar(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF111827),
              elevation: 0,
              title: const Text('朋友圈'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.camera_alt_outlined),
                  tooltip: '发布',
                  onPressed: () => _openPostMoment(context),
                ),
              ],
            )
          : null,
      body: SafeArea(
        // 发现页无 AppBar：安全区外再留一点顶距
        top: !widget.showAppBar,
        child: RefreshIndicator(
            onRefresh: () async => _reload(),
            child: FutureBuilder<dynamic>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildFeedModeToggleRow(context),
                      Expanded(
                        child: ListView(
                          primary: false,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          children: [
                            const SizedBox(height: 16),
                            Center(child: Text('加载失败：${snap.error}')),
                          ],
                        ),
                      ),
                    ],
                  );
                }
                final list = (snap.data as List?) ?? [];
                if (list.isEmpty) {
                  final emptyHint = _mode == _MomentFeedMode.liked
                      ? '暂无点赞的动态，在「最新」里给帖子点个赞'
                      : (!widget.showAppBar ? '暂无动态，点右侧 + 发布' : '暂无动态');
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildFeedModeToggleRow(context),
                      Expanded(
                        child: ListView(
                          primary: false,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          children: [
                            const SizedBox(height: 16),
                            Center(child: Text(emptyHint)),
                          ],
                        ),
                      ),
                    ],
                  );
                }
                final feed = List<Map<String, dynamic>>.from(list);
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = constraints.maxWidth >= 600 ? 3 : 2;
                    final columnWidth = (constraints.maxWidth - 12 * (crossAxisCount + 1)) / crossAxisCount;
                    final items = feed.map((m) {                  final nick = m['authorNickname'] as String? ?? '';
                    final content = m['content'] as String? ?? '';
                    final authorAvatarUrl = m['authorAvatarUrl'] as String?;
                    final imageUrls = (m['imageUrls'] as List? ?? const []).map((e) => e?.toString() ?? '').where((e) => e.isNotEmpty).toList();
                    final vis = m['visibility'] as String?;
                    final authorId = (m['userId'] as num?)?.toInt();
                    final showVisToMe = _selfId != null && authorId == _selfId;
                    final time = _formatMomentTime(m['createdAt']);
                    final meta = showVisToMe && (vis != null && vis.isNotEmpty) ? '${_visLabel(vis)} · $time' : time;
                    final momentId = (m['id'] as num?)?.toInt() ?? 0;
                    final avatarProvider = AvatarUtils.providerFromUrl(authorAvatarUrl);
                    return SizedBox(
                      width: columnWidth,
                      child: _MomentCard(
                        momentId: momentId,
                        nick: nick,
                        content: content,
                        avatarProvider: avatarProvider,
                        imageUrls: imageUrls,
                        meta: meta,
                        canDelete: showVisToMe && momentId != 0,
                        onDelete: momentId == 0
                            ? null
                            : () async {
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
                                if (ok != true || !context.mounted) return;
                                try {
                                  await ApiClient.instance.delete('/api/moments/$momentId');
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已删除')));
                                  _reload();
                                } on ApiException catch (e) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
                                }
                              },
                        onOpenDetail: (focusComment) async {
                          await Navigator.push<void>(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => MomentDetailPage(
                                momentId: momentId,
                                authorUserId: authorId ?? 0,
                                viewerUserId: _selfId,
                                nick: nick,
                                content: content,
                                avatarUrl: authorAvatarUrl,
                                imageUrls: imageUrls,
                                meta: meta,
                                canDelete: showVisToMe && momentId != 0,
                                openCommentFocus: focusComment,
                                onDeleted: _reload,
                              ),
                            ),
                          );
                          if (context.mounted) _reload();
                        },
                        onTapImage: (idx) {
                          final resolved = imageUrls.map(momentMediaAbsoluteUrl).toList();
                          _openMomentPhotos(context, resolved, idx);
                        },
                      ),
                    );
                  }).toList();
                    final cols = List.generate(crossAxisCount, (_) => <Widget>[]);
                    for (var i = 0; i < items.length; i++) {
                      cols[i % crossAxisCount].add(items[i]);
                    }
                    final bottomInset = MediaQuery.paddingOf(context).bottom;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildFeedModeToggleRow(context),
                        Expanded(
                          child: ListView(
                            primary: false,
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottomInset),
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (var i = 0; i < cols.length; i++) ...[
                                    Expanded(child: Column(children: cols[i])),
                                    if (i != cols.length - 1) const SizedBox(width: 12),
                                  ],
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(8, 28, 8, 8),
                                child: Center(
                                  child: Text(
                                    '我也是有底线的',
                                    style: TextStyle(fontSize: 13, color: Colors.grey.shade500, height: 1.2),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
      ),
    );
  }
}

class _FeedToggle extends StatelessWidget {
  const _FeedToggle({required this.selected, required this.label, required this.onTap});

  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF07C160) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: selected ? Colors.white : const Color(0xFF111827), fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class _MomentCard extends StatefulWidget {
  const _MomentCard({
    required this.momentId,
    required this.nick,
    required this.content,
    required this.avatarProvider,
    required this.imageUrls,
    required this.meta,
    required this.canDelete,
    required this.onDelete,
    required this.onOpenDetail,
    required this.onTapImage,
  });

  final int momentId;
  final String nick;
  final String content;
  final ImageProvider? avatarProvider;
  final List<String> imageUrls;
  final String meta;
  final bool canDelete;
  final VoidCallback? onDelete;
  /// `focusComment==true`：从评论按钮进入，详情聚焦输入框
  final Future<void> Function(bool focusComment) onOpenDetail;
  final void Function(int index) onTapImage;

  @override
  State<_MomentCard> createState() => _MomentCardState();
}

class _MomentCardState extends State<_MomentCard> {
  bool _expanded = false;
  bool _loading = true;
  bool _liked = false;
  bool _collected = false;
  int _likeCount = 0;
  int _commentCount = 0;
  int _collectCount = 0;
  bool _likeBusy = false;
  bool _collectBusy = false;

  @override
  void initState() {
    super.initState();
    _loadActions();
  }

  @override
  void didUpdateWidget(covariant _MomentCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.momentId != widget.momentId) {
      setState(() {
        _loading = true;
        _likeBusy = false;
        _collectBusy = false;
      });
      _loadActions();
    }
  }

  Future<void> _loadActions() async {
    try {
      final raw = await ApiClient.instance.get('/api/moments/${widget.momentId}/actions');
      final data = _momentActionMap(raw);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _likeCount = _momentReadInt(data, ['likeCount', 'like_count'], 0);
        _commentCount = _momentReadInt(data, ['commentCount', 'comment_count'], 0);
        _collectCount = _momentReadInt(data, ['collectCount', 'collect_count'], 0);
        _liked = _momentReadBool(data, ['likedByMe', 'liked_by_me'], false);
        _collected = _momentReadBool(data, ['collectedByMe', 'collected_by_me'], false);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _mergeActionPayload(dynamic raw) {
    final data = _momentActionMap(raw);
    _likeCount = _momentReadInt(data, ['likeCount', 'like_count'], _likeCount);
    _commentCount = _momentReadInt(data, ['commentCount', 'comment_count'], _commentCount);
    _collectCount = _momentReadInt(data, ['collectCount', 'collect_count'], _collectCount);
    _liked = _momentReadBool(data, ['likedByMe', 'liked_by_me'], _liked);
    _collected = _momentReadBool(data, ['collectedByMe', 'collected_by_me'], _collected);
  }

  Future<void> _toggleLike() async {
    if (_likeBusy) return;
    final prevLiked = _liked;
    final prevCount = _likeCount;
    setState(() {
      _likeBusy = true;
      _liked = !_liked;
      _likeCount = (_likeCount + (_liked ? 1 : -1)).clamp(0, 999999);
    });
    try {
      final raw = await ApiClient.instance.post('/api/moments/${widget.momentId}/like', <String, dynamic>{});
      if (!mounted) return;
      setState(() {
        _mergeActionPayload(raw);
        _likeBusy = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _liked = prevLiked;
        _likeCount = prevCount;
        _likeBusy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _liked = prevLiked;
        _likeCount = prevCount;
        _likeBusy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _toggleCollect() async {
    if (_collectBusy) return;
    final prevCollected = _collected;
    final prevCount = _collectCount;
    setState(() {
      _collectBusy = true;
      _collected = !_collected;
      _collectCount = (_collectCount + (_collected ? 1 : -1)).clamp(0, 999999);
    });
    try {
      final raw = await ApiClient.instance.post('/api/moments/${widget.momentId}/collect', <String, dynamic>{});
      if (!mounted) return;
      setState(() {
        _mergeActionPayload(raw);
        _collectBusy = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _collected = prevCollected;
        _collectCount = prevCount;
        _collectBusy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _collected = prevCollected;
        _collectCount = prevCount;
        _collectBusy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.imageUrls.length;

    Widget imageArea;
    if (count == 0) {
      imageArea = Container(color: const Color(0xFFF3F4F6), alignment: Alignment.center, child: const Icon(Icons.image_outlined, color: Colors.black26, size: 38));
    } else if (count == 1) {
      imageArea = GestureDetector(
        onTap: () => widget.onTapImage(0),
        child: _MomentImage(url: momentMediaAbsoluteUrl(widget.imageUrls[0])),
      );
    } else if (count == 2) {
      imageArea = Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => widget.onTapImage(0),
              child: _MomentImage(url: momentMediaAbsoluteUrl(widget.imageUrls[0])),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: GestureDetector(
              onTap: () => widget.onTapImage(1),
              child: _MomentImage(url: momentMediaAbsoluteUrl(widget.imageUrls[1])),
            ),
          ),
        ],
      );
    } else {
      final shown = widget.imageUrls.take(3).toList();
      imageArea = GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: shown.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 4, mainAxisSpacing: 4),
        itemBuilder: (context, i) => GestureDetector(
          onTap: () => widget.onTapImage(i),
          child: _MomentImage(url: momentMediaAbsoluteUrl(shown[i])),
        ),
      );
    }

    final mediaHeight = _mediaHeight(count, widget.content.length);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.onOpenDetail(false),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 10, 8),
                  child: Row(
                    children: [
                      CircleAvatar(radius: 16, backgroundColor: const Color(0xFFE5E7EB), backgroundImage: widget.avatarProvider, child: widget.avatarProvider == null ? const Icon(Icons.person, size: 18, color: Colors.black45) : null),
                      const SizedBox(width: 8),
                      Expanded(child: Text(widget.nick, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14))),
                      if (widget.canDelete)
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.more_horiz, color: Colors.black45, size: 20),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                          onSelected: (v) {
                            if (v == 'delete') widget.onDelete?.call();
                          },
                          itemBuilder: (ctx) => const [PopupMenuItem(value: 'delete', child: Text('删除'))],
                        ),
                    ],
                  ),
                ),
                if (widget.content.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                    child: LayoutBuilder(
                      builder: (context, c) {
                        const style = TextStyle(fontSize: 13, height: 1.4, color: Color(0xFF111827));
                        final tp = TextPainter(text: TextSpan(text: widget.content, style: style), maxLines: 2, textDirection: TextDirection.ltr)..layout(maxWidth: c.maxWidth);
                        final overflow = tp.didExceedMaxLines;
                        if (!overflow || _expanded) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(widget.content, style: style),
                              if (_expanded && overflow)
                                GestureDetector(
                                  onTap: () => setState(() => _expanded = false),
                                  child: const Padding(
                                    padding: EdgeInsets.only(top: 4),
                                    child: Text('收起', style: TextStyle(color: Color(0xFF07C160), fontSize: 12, fontWeight: FontWeight.w600)),
                                  ),
                                ),
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.content, maxLines: 2, overflow: TextOverflow.ellipsis, style: style),
                            const SizedBox(height: 4),
                            GestureDetector(onTap: () => setState(() => _expanded = true), child: const Text('展开全文', style: TextStyle(color: Color(0xFF07C160), fontSize: 12, fontWeight: FontWeight.w600))),
                          ],
                        );
                      },
                    ),
                  ),
                if (count > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(height: mediaHeight, child: imageArea),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                  child: Row(
                    children: [
                      Expanded(child: Text(widget.meta, style: TextStyle(fontSize: 11, color: Colors.grey.shade600))),
                      if (_loading) const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    _ActionChip(
                      icon: _liked ? Icons.favorite : Icons.favorite_border,
                      label: _likeCount.toString(),
                      active: _liked,
                      busy: _likeBusy,
                      onTap: _toggleLike,
                    ),
                    const SizedBox(width: 8),
                    _ActionChip(
                      icon: Icons.mode_comment_outlined,
                      label: _commentCount.toString(),
                      onTap: () => widget.onOpenDetail(true),
                    ),
                    const SizedBox(width: 8),
                    _ActionChip(
                      icon: _collected ? Icons.bookmark : Icons.bookmark_border,
                      label: _collectCount.toString(),
                      active: _collected,
                      busy: _collectBusy,
                      onTap: _toggleCollect,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

double _mediaHeight(int count, int textLength) {
  if (count == 1) return 240 + (textLength > 40 ? 10 : 0);
  if (count == 2) return 170;
  return 208;
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({required this.icon, required this.label, required this.onTap, this.active = false, this.busy = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: busy ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFE8F5E9) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (busy)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(icon, size: 18, color: active ? const Color(0xFF07C160) : Colors.black45),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(fontSize: 12, color: active ? const Color(0xFF07C160) : const Color(0xFF4B5563), fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

class _MomentImage extends StatelessWidget {
  const _MomentImage({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, __, ___) => Container(
        color: const Color(0xFFF3F4F6),
        alignment: Alignment.center,
        child: const Icon(Icons.broken_image_outlined, color: Colors.black26, size: 36),
      ),
    );
  }
}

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
