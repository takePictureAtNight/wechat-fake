import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _inited = false;
  /// 原生侧未链接（常见于 iOS 加依赖后未 pod install / 仅热重载）时为 false
  bool _nativeAvailable = true;
  final ValueNotifier<GroupOpenTarget?> pendingGroupOpen = ValueNotifier<GroupOpenTarget?>(null);

  Future<void> initializeAndRequestPermission() async {
    if (_inited) return;
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    const initSettings = InitializationSettings(android: androidInit, iOS: iosInit);
    try {
      await _plugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (resp) => _handlePayload(resp.payload),
      );
      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        _handlePayload(launchDetails?.notificationResponse?.payload);
      }

      if (Platform.isAndroid) {
        await _plugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
      } else if (Platform.isIOS) {
        await _plugin
            .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true);
      }
    } on MissingPluginException catch (e, st) {
      _nativeAvailable = false;
      debugPrint('NotificationService: 本地通知插件未注册（请 iOS 执行 pod install 后完整重编译）：$e\n$st');
    } catch (e, st) {
      _nativeAvailable = false;
      debugPrint('NotificationService: 初始化失败：$e\n$st');
    } finally {
      _inited = true;
    }
  }

  Future<void> showGroupMessage({
    required int id,
    required int groupId,
    required String title,
    required String body,
  }) async {
    if (!_nativeAvailable) {
      return;
    }
    if (!_inited) {
      await initializeAndRequestPermission();
    }
    if (!_nativeAvailable) {
      return;
    }
    const android = AndroidNotificationDetails(
      'group_message_channel',
      '群聊消息',
      channelDescription: '群聊新消息提醒',
      importance: Importance.high,
      priority: Priority.high,
      ticker: 'message',
    );
    const ios = DarwinNotificationDetails();
    const details = NotificationDetails(android: android, iOS: ios);
    final payload = jsonEncode({'type': 'GROUP', 'groupId': groupId, 'title': title});
    try {
      await _plugin.show(id, title, body, details, payload: payload);
    } on MissingPluginException catch (_) {
      _nativeAvailable = false;
    }
  }

  void clearPendingGroupOpen() {
    pendingGroupOpen.value = null;
  }

  void _handlePayload(String? payload) {
    if (payload == null || payload.trim().isEmpty) return;
    try {
      final m = jsonDecode(payload) as Map<String, dynamic>;
      final type = m['type']?.toString();
      if (type != 'GROUP') return;
      final gid = (m['groupId'] as num?)?.toInt();
      if (gid == null || gid <= 0) return;
      pendingGroupOpen.value = GroupOpenTarget(
        groupId: gid,
        title: m['title']?.toString(),
      );
    } catch (_) {}
  }
}

class GroupOpenTarget {
  GroupOpenTarget({required this.groupId, this.title});

  final int groupId;
  final String? title;
}

