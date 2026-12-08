import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/app_notification.dart';
import '../models/seat.dart';

/// Talks to the seat checker server.
/// Server address comes from .env (or Settings override).
class ApiService {
  static const _timeout = Duration(seconds: 10);

  Future<String> _base() async =>
      AppConfig.cleanBase(await AppConfig.serverUrl());

  Future<Map<String, dynamic>> _getJson(String path) async {
    final base = await _base();
    final resp = await http.get(Uri.parse('$base$path')).timeout(_timeout);
    if (resp.statusCode != 200) {
      throw Exception('Server error ${resp.statusCode}');
    }
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, dynamic> body, {
    bool withApiKey = false,
  }) async {
    final base = await _base();
    final headers = {'Content-Type': 'application/json'};
    if (withApiKey && AppConfig.apiKey.isNotEmpty) {
      headers['X-API-Key'] = AppConfig.apiKey;
    }
    final resp = await http
        .post(Uri.parse('$base$path'), headers: headers, body: jsonEncode(body))
        .timeout(_timeout);
    if (resp.statusCode != 200) {
      throw Exception('Server error ${resp.statusCode}');
    }
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  /// Is the server reachable?
  Future<bool> ping() async {
    try {
      final data = await _getJson('/');
      return data['ok'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<CheckerStatus> fetchStatus() async {
    return CheckerStatus.fromJson(await _getJson('/api/status'));
  }

  Future<List<Seat>> fetchSeats() async {
    final data = await _getJson('/api/seats');
    final list = (data['seats'] as List?) ?? [];
    return list
        .map((e) => Seat.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<AppNotification>> fetchHistory() async {
    final data = await _getJson('/api/history?limit=50');
    final list = (data['alerts'] as List?) ?? [];
    return list
        .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Send this phone's FCM token to the server.
  Future<void> registerToken(String token, String deviceName) async {
    await _postJson('/api/register', {
      'token': token,
      'device_name': deviceName,
    });
  }

  /// Ask the server to send a test push to all phones.
  /// Returns how many phones got it.
  Future<int> sendTestNotification() async {
    final data = await _postJson(
      '/api/test-notification',
      {},
      withApiKey: true,
    );
    return (data['sent'] as num?)?.toInt() ?? 0;
  }
}
