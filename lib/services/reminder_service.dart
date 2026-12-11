import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReminderItem {
  const ReminderItem({required this.id, required this.title, required this.atMillis, this.repeatType = 'none'});
  final int id;
  final String title;
  final int atMillis;
  final String repeatType;
  DateTime get dateTime => DateTime.fromMillisecondsSinceEpoch(atMillis);
  String get whenLabel {
    final d = dateTime;
    final date = '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    final time = '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    final repeat = repeatType == 'daily' ? ' • Daily' : repeatType == 'weekly' ? ' • Weekly' : '';
    return '$date • $time$repeat';
  }
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'atMillis': atMillis, 'repeatType': repeatType};
  factory ReminderItem.fromJson(Map<String, dynamic> json) => ReminderItem(
    id: json['id'] as int, title: json['title'] as String, atMillis: json['atMillis'] as int,
    repeatType: json['repeatType'] as String? ?? 'none');
}

class ReminderService {
  ReminderService._();
  static const MethodChannel _channel = MethodChannel('avantika/reminders');
  static const String _storageKey = 'avantika_local_reminders';

  static Future<List<ReminderItem>> list() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey) ?? '[]';
    try {
      final values = (jsonDecode(raw) as List).cast<Map>();
      final items = values.map((e) => ReminderItem.fromJson(Map<String, dynamic>.from(e))).toList();
      items.removeWhere((e) => e.repeatType == 'none' && e.atMillis <= DateTime.now().millisecondsSinceEpoch);
      items.sort((a, b) => a.atMillis.compareTo(b.atMillis));
      return items;
    } catch (_) {
      return [];
    }
  }

  static Future<void> schedule(String title, DateTime at, {String repeatType = 'none'}) async {
    if (!at.isAfter(DateTime.now())) throw ArgumentError('Reminder time must be in the future.');
    final id = DateTime.now().millisecondsSinceEpoch.remainder(2000000000);
    await _channel.invokeMethod<void>('schedule', {
      'id': id, 'title': title, 'atMillis': at.millisecondsSinceEpoch, 'repeatType': repeatType,
    });
    final prefs = await SharedPreferences.getInstance();
    final items = await list();
    items.add(ReminderItem(id: id, title: title, atMillis: at.millisecondsSinceEpoch, repeatType: repeatType));
    await prefs.setString(_storageKey, jsonEncode(items.map((e) => e.toJson()).toList()));
  }

  static Future<void> cancel(int id) async {
    await _channel.invokeMethod<void>('cancel', {'id': id});
    final prefs = await SharedPreferences.getInstance();
    final items = await list();
    items.removeWhere((e) => e.id == id);
    await prefs.setString(_storageKey, jsonEncode(items.map((e) => e.toJson()).toList()));
  }
}
