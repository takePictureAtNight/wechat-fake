import 'package:flutter/material.dart';

import 'api_client.dart';

/// 扫一扫结果：群推荐码 / 好友邀请码（与消息页逻辑一致）
class ScanUtil {
  ScanUtil._();

  static Future<void> handleScan(BuildContext context, String raw) async {
    if (raw.isEmpty) return;
    final upper = raw.toUpperCase();
    try {
      if (upper.startsWith('GROUP:')) {
        final code = raw.substring(raw.indexOf(':') + 1).trim();
        await ApiClient.instance.post('/api/groups/join', {'inviteCode': code});
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已加入群聊')));
        return;
      }
      if (upper.startsWith('FRIEND:')) {
        final code = raw.substring(raw.indexOf(':') + 1).trim();
        await ApiClient.instance.post('/api/friends/request-by-code', {'code': code});
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已发送好友申请')));
        return;
      }
      await ApiClient.instance.post('/api/groups/join', {'inviteCode': raw});
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已加入群聊')));
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }
}
