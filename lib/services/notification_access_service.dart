import 'package:flutter/services.dart';

class NotificationAccessService {
  NotificationAccessService._();
  static const MethodChannel _channel = MethodChannel('avantika/notifications');

  static Future<bool> hasAccess() async =>
      await _channel.invokeMethod<bool>('hasAccess') ?? false;

  static Future<void> openAccessSettings() =>
      _channel.invokeMethod<void>('openAccessSettings');

  static Future<List<Map<String, dynamic>>> recent() async {
    final raw = await _channel.invokeListMethod<dynamic>('getNotifications') ?? [];
    return raw.whereType<Map>().map((item) =>
      item.map((key, value) => MapEntry('$key', value))
    ).cast<Map<String, dynamic>>().toList();
  }

  static Future<void> clear() => _channel.invokeMethod<void>('clearNotifications');
}
