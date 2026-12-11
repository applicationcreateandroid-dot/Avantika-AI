import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Small, user-controlled memory stored locally on this device.
/// Notes are never uploaded to the AI service automatically.
class UserMemoryStore {
  UserMemoryStore._();

  static const _key = 'avantika_user_memory_v1';

  static Future<int> savedNoteCount() async => (await _load()).length;\n\n  static Future<void> clearSavedNotes() async => _save([]);\n\n  static Future<String?> handleCommand(String raw) async {
    final text = raw.trim();
    final lower = text.toLowerCase();

    const rememberPrefixes = [
      'remember that ', 'remember ', 'yaad rakhna ', 'yaad rakho ',
      'याद रखना ', 'याद रखो ',
    ];
    for (final prefix in rememberPrefixes) {
      if (lower.startsWith(prefix)) {
        final note = text.substring(prefix.length).trim();
        if (note.isEmpty) return 'Kya yaad rakhna hai?';
        final notes = await _load();
        notes.removeWhere((item) => item.toLowerCase() == note.toLowerCase());
        notes.insert(0, note);
        if (notes.length > 30) notes.removeRange(30, notes.length);
        await _save(notes);
        return 'Theek hai, maine ye baat is phone par privately save kar li: $note';
      }
    }

    if (_matches(lower, [
      'what do you remember', 'show my memories', 'meri yaadein batao',
      'mujhe kya yaad hai', 'tumhe kya yaad hai', 'kya yaad rakha hai',
      'मेरी यादें बताओ', 'तुम्हें क्या याद है', 'क्या याद रखा है',
    ])) {
      final notes = await _load();
      if (notes.isEmpty) return 'Abhi koi personal note save nahi hai.';
      return 'Aapki device par saved notes:\n' +
          notes.asMap().entries.map((e) => '${e.key + 1}. ${e.value}').join('\n');
    }

    if (_matches(lower, [
      'forget all memories', 'clear my memories', 'sab yaadein bhool jao',
      'meri saari yaadein mita do', 'सारी यादें मिटा दो', 'सब यादें भूल जाओ',
    ])) {
      await _save([]);
      return 'Aapke Avantika ke local saved notes clear kar diye gaye.';
    }
    return null;
  }

  static bool _matches(String value, List<String> phrases) =>
      phrases.any((phrase) => value == phrase || value.startsWith('$phrase '));

  static Future<List<String>> _load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded.whereType<String>().map((s) => s.trim())
          .where((s) => s.isNotEmpty).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _save(List<String> notes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(notes));
  }
}
