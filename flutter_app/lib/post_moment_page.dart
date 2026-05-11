import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'api_client.dart';
import 'avatar_utils.dart';

class PostMomentPage extends StatefulWidget {
  const PostMomentPage({super.key});

  @override
  State<PostMomentPage> createState() => _PostMomentPageState();
}

class _PostMomentPageState extends State<PostMomentPage> {
  final _content = TextEditingController();
  String _vis = 'ALL';
  List<dynamic> _groups = [];
  final Set<int> _selectedGroups = {};
  final List<String> _imageUrls = [];
  bool _uploading = false;
  bool _posting = false;

  @override
  void initState() {
    super.initState();
    _loadGroups();
  }

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  Future<void> _loadGroups() async {
    try {
      final g = await ApiClient.instance.get('/api/groups/mine') as List<dynamic>;
      setState(() => _groups = g);
    } catch (_) {}
  }

  Future<void> _submit() async {
    final text = _content.text.trim();
    if (text.isEmpty && _imageUrls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请输入文字或选择图片')));
      return;
    }
    if (_vis == 'GROUPS' && _selectedGroups.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请选择至少一个群')));
      return;
    }
    setState(() => _posting = true);
    try {
      await ApiClient.instance.post('/api/moments', {
        'content': text,
        'imageUrls': _imageUrls,
        'visibility': _vis,
        if (_vis == 'GROUPS') 'visibleGroupIds': _selectedGroups.toList(),
      });
      if (!mounted) return;
      Navigator.pop(context);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) {
        setState(() => _posting = false);
      }
    }
  }

  Future<void> _pickAndUpload(ImageSource source) async {
    if (_uploading || _imageUrls.length >= 9) return;
    setState(() => _uploading = true);
    try {
      final file = await AvatarUtils.pickImageFile(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (file == null) return;
      final url = await ApiClient.instance.uploadImage(file);
      if (!mounted) return;
      setState(() {
        if (_imageUrls.length < 9) {
          _imageUrls.add(url);
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _chooseImageSource() async {
    if (_imageUrls.length >= 9) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('最多选择9张图片')));
      return;
    }
    await showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('拍照'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _pickAndUpload(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('从相册选择'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _pickAndUpload(ImageSource.gallery);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('发表动态'),
        actions: [
          TextButton(
            onPressed: _posting ? null : _submit,
            child: Text(
              _posting ? '发表中...' : '发表',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _content,
            minLines: 5,
            maxLines: 12,
            decoration: const InputDecoration(hintText: '这一刻的想法...', alignLabelWithHint: true),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (int i = 0; i < _imageUrls.length; i++)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image(
                        image: AvatarUtils.providerFromUrl(_imageUrls[i])!,
                        width: 90,
                        height: 90,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      right: -4,
                      top: -6,
                      child: IconButton(
                        onPressed: () => setState(() => _imageUrls.removeAt(i)),
                        icon: const Icon(Icons.cancel, size: 20, color: Colors.black54),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ),
                  ],
                ),
              if (_imageUrls.length < 9)
                InkWell(
                  onTap: _uploading ? null : _chooseImageSource,
                  child: Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: _uploading
                        ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
                        : const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_a_photo_outlined, color: Colors.black54),
                              SizedBox(height: 4),
                              Text('拍照/相册', style: TextStyle(fontSize: 11, color: Colors.black54)),
                            ],
                          ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          const Text('谁可以看', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          RadioListTile<String>(
            title: const Text('好友可见'),
            value: 'ALL',
            groupValue: _vis,
            onChanged: (v) => setState(() => _vis = v!),
          ),
          RadioListTile<String>(
            title: const Text('仅自己可见'),
            value: 'SELF',
            groupValue: _vis,
            onChanged: (v) => setState(() => _vis = v!),
          ),
          RadioListTile<String>(
            title: const Text('指定群聊成员可见（可多选）'),
            value: 'GROUPS',
            groupValue: _vis,
            onChanged: (v) => setState(() => _vis = v!),
          ),
          if (_vis == 'GROUPS') ...[
            const Divider(),
            if (_groups.isEmpty)
              const Text('你还没有加入任何群', style: TextStyle(color: Colors.grey))
            else
              ..._groups.map((g) {
                final m = g as Map<String, dynamic>;
                final id = (m['id'] as num).toInt();
                final name = m['name'] as String? ?? '';
                return CheckboxListTile(
                  value: _selectedGroups.contains(id),
                  onChanged: (c) {
                    setState(() {
                      if (c == true) {
                        _selectedGroups.add(id);
                      } else {
                        _selectedGroups.remove(id);
                      }
                    });
                  },
                  title: Text(name),
                );
              }),
          ],
        ],
      ),
    );
  }
}
