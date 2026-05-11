import 'package:flutter/material.dart';

import '../api_client.dart';
import '../avatar_utils.dart';
import '../post_moment_page.dart';
import '../session_store.dart';

class MomentsTab extends StatefulWidget {
  const MomentsTab({super.key});

  @override
  State<MomentsTab> createState() => _MomentsTabState();
}

class _MomentsTabState extends State<MomentsTab> {
  Future<dynamic>? _future;
  int? _selfId;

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
      _future = ApiClient.instance.get('/api/moments/feed');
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

  /// 后端常为 ISO-8601（含 `T`），展示时改为本地易读样式
  String _formatMomentTime(Object? raw) {
    if (raw == null) return '';
    var s = raw.toString().trim();
    if (s.isEmpty) return '';
    s = s.replaceFirst(RegExp(r'[Tt]'), ' ');
    final dot = s.indexOf('.');
    if (dot > 0) {
      s = s.substring(0, dot);
    }
    final plus = s.indexOf('+');
    if (plus > 10) {
      s = s.substring(0, plus).trim();
    }
    if (s.endsWith('Z')) {
      s = s.substring(0, s.length - 1).trim();
    }
    return s;
  }

  String _momentImageFullUrl(String url) {
    final u = url.trim();
    if (u.startsWith('http://') || u.startsWith('https://')) return u;
    return '${ApiClient.instance.baseUrl}$u';
  }

  void _openMomentPhotos(BuildContext context, List<String> urls, int initialIndex) {
    if (urls.isEmpty) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (ctx) => _MomentGalleryPage(urls: urls, initialIndex: initialIndex.clamp(0, urls.length - 1)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _reload,
          child: const Text('朋友圈'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.camera_alt_outlined),
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const PostMomentPage()));
              _reload();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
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
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('加载失败：${snap.error}'),
                  ),
                ],
              );
            }
            final list = (snap.data as List?) ?? [];
            if (list.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text('暂无动态，点击右上角相机发布')),
                ],
              );
            }
            return ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: list.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final m = list[i] as Map<String, dynamic>;
                final nick = m['authorNickname'] as String? ?? '';
                final content = m['content'] as String? ?? '';
                final authorAvatarUrl = m['authorAvatarUrl'] as String?;
                final imageUrls = (m['imageUrls'] as List? ?? const []);
                final vis = m['visibility'] as String?;
                final authorId = (m['userId'] as num?)?.toInt();
                final showVisToMe = _selfId != null && authorId == _selfId;
                final time = _formatMomentTime(m['createdAt']);
                final meta = showVisToMe && (vis != null && vis.isNotEmpty) ? '${_visLabel(vis)} · $time' : time;
                final momentId = (m['id'] as num?)?.toInt();
                return ListTile(
                  tileColor: Colors.white,
                  isThreeLine: true,
                  leading: CircleAvatar(
                    backgroundColor: Colors.grey.shade200,
                    backgroundImage: AvatarUtils.providerFromUrl(authorAvatarUrl),
                    child: AvatarUtils.providerFromUrl(authorAvatarUrl) == null
                        ? const Icon(Icons.person)
                        : null,
                  ),
                  title: Text(nick, style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: showVisToMe && momentId != null
                      ? PopupMenuButton<String>(
                          icon: const Icon(Icons.more_horiz, color: Colors.black45),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                          onSelected: (v) async {
                            if (v != 'delete') return;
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
                          itemBuilder: (ctx) => const [
                            PopupMenuItem(value: 'delete', child: Text('删除')),
                          ],
                        )
                      : null,
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (content.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(content),
                      ],
                      if (imageUrls.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Builder(
                          builder: (ctx) {
                            final resolved = imageUrls.map((u) => _momentImageFullUrl(u?.toString() ?? '')).toList();
                            return Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: List.generate(imageUrls.length, (idx) {
                                final full = resolved[idx];
                                return GestureDetector(
                                  onTap: () => _openMomentPhotos(ctx, resolved, idx),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: Image.network(
                                      full,
                                      width: 82,
                                      height: 82,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        width: 82,
                                        height: 82,
                                        color: Colors.grey.shade200,
                                        alignment: Alignment.center,
                                        child: const Icon(Icons.broken_image_outlined, color: Colors.black38),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            );
                          },
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(meta, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                    ],
                  ),
                );
              },
            );
          },
        ),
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
                        value: prog.expectedTotalBytes != null
                            ? prog.cumulativeBytesLoaded / prog.expectedTotalBytes!
                            : null,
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
