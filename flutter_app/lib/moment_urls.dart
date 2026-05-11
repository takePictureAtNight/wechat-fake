import 'api_client.dart';

/// 动态图片等资源：接口多为相对路径，拼 baseUrl 供网络加载。
String momentMediaAbsoluteUrl(String raw) {
  final u = raw.trim();
  if (u.isEmpty) return u;
  if (u.startsWith('http://') || u.startsWith('https://')) return u;
  return '${ApiClient.instance.baseUrl}$u';
}
