import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ChatMessage {
  const ChatMessage({required this.text, required this.role, required this.createdAt});
  final String text;
  final String role;
  final DateTime createdAt;
  Map<String, Object?> toJson() => {'text': text, 'role': role, 'createdAt': createdAt.toIso8601String()};
  factory ChatMessage.fromJson(Map<String, Object?> json) => ChatMessage(
    text: json['text'] as String? ?? '',
    role: json['role'] as String? ?? 'user',
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
  );
}

class ChatSession {
  const ChatSession({required this.id, required this.title, required this.updatedAt, required this.messages});
  final String id, title;
  final DateTime updatedAt;
  final List<ChatMessage> messages;
  Map<String, Object?> toJson() => {'id': id, 'title': title, 'updatedAt': updatedAt.toIso8601String(), 'messages': messages.map((m) => m.toJson()).toList()};
  factory ChatSession.fromJson(Map<String, Object?> json) {
    final raw = json['messages'];
    final messages = raw is List ? raw.whereType<Map>().map((m) => ChatMessage.fromJson(Map<String, Object?>.from(m))).toList() : <ChatMessage>[];
    return ChatSession(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'New chat',
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
      messages: messages,
    );
  }
}

class ChatHistoryStore {
  static const _key = 'avantika_chat_sessions_v1';
  Future<List<ChatSession>> loadSessions() async {
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final data = jsonDecode(raw);
      if (data is! List) return [];
      final sessions = data.whereType<Map>().map((m) => ChatSession.fromJson(Map<String, Object?>.from(m))).where((s) => s.id.isNotEmpty).toList();
      sessions.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return sessions;
    } catch (_) { return []; }
  }

  Future<ChatSession> addMessage({String? sessionId, required String text, required String role}) async {
    final clean = text.trim();
    if (clean.isEmpty) throw ArgumentError('Message cannot be empty.');
    final sessions = await loadSessions();
    final now = DateTime.now();
    final index = sessions.indexWhere((s) => s.id == sessionId);
    late ChatSession updated;
    if (index >= 0) {
      final old = sessions.removeAt(index);
      updated = ChatSession(id: old.id, title: old.title, updatedAt: now, messages: [...old.messages, ChatMessage(text: clean, role: role, createdAt: now)]);
    } else {
      final id = now.microsecondsSinceEpoch.toString();
      final title = clean.replaceAll('\n', ' ');
      updated = ChatSession(id: id, title: title.length > 42 ? '${title.substring(0, 42)}…' : title, updatedAt: now, messages: [ChatMessage(text: clean, role: role, createdAt: now)]);
    }
    sessions.insert(0, updated);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(sessions.map((s) => s.toJson()).toList()));
    return updated;
  }

  Future<void> deleteSession(String id) async {
    final sessions = await loadSessions()..removeWhere((s) => s.id == id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(sessions.map((s) => s.toJson()).toList()));
  }
}
