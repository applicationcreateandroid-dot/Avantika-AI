import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class SmartHomeService {
  static const _storage = FlutterSecureStorage();
  static const _urlKey = 'avantika_home_assistant_url';
  static const _tokenKey = 'avantika_home_assistant_token';

  Future<void> saveConnection(String url, String token) async {
    final normalized = url.trim().replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(normalized);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty ||
        !['http', 'https'].contains(uri.scheme)) {
      throw const FormatException('Valid Home Assistant URL enter karein.');
    }
    if (token.trim().isEmpty) throw const FormatException('Access token required hai.');
    await _storage.write(key: _urlKey, value: normalized);
    await _storage.write(key: _tokenKey, value: token.trim());
  }

  Future<void> clearConnection() async {
    await _storage.delete(key: _urlKey);
    await _storage.delete(key: _tokenKey);
  }

  Future<bool> isConfigured() async =>
      (await _storage.read(key: _urlKey)) != null &&
      (await _storage.read(key: _tokenKey)) != null;

  Future<Map<String, dynamic>> _request(String path, {String method = 'GET', Map<String, dynamic>? body}) async {
    final base = await _storage.read(key: _urlKey);
    final token = await _storage.read(key: _tokenKey);
    if (base == null || token == null) throw StateError('Home Assistant connection configure karein.');
    final uri = Uri.parse('$base$path');
    final headers = {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'};
    final response = method == 'POST'
      ? await http.post(uri, headers: headers, body: jsonEncode(body ?? const {})).timeout(const Duration(seconds: 15))
      : await http.get(uri, headers: headers).timeout(const Duration(seconds: 15));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('Home Assistant error: HTTP ${response.statusCode}');
    }
    if (response.body.isEmpty) return {};
    final decoded = jsonDecode(response.body);
    if (decoded is List) return {'items': decoded};
    if (decoded is Map<String, dynamic>) return decoded;
    return {'value': decoded};
  }

  Future<List<Map<String, dynamic>>> getEntities() async {
    final result = await _request('/api/states');
    final items = result['items'];
    if (items is! List) return [];
    return items.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> toggle(String entityId, bool turnOn) async {
    final domain = entityId.split('.').first;
    const supported = {'light', 'switch', 'input_boolean', 'fan'};
    if (!supported.contains(domain)) throw StateError('Is entity type ka control abhi supported nahi hai.');
    await _request('/api/services/$domain/${turnOn ? 'turn_on' : 'turn_off'}',
      method: 'POST', body: {'entity_id': entityId});
  }

  Future<void> testConnection() async {
    await _request('/api/');
  }
}

class HttpException implements Exception {
  final String message;
  const HttpException(this.message);
  @override
  String toString() => message;
}
