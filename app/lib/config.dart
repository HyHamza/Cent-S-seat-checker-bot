import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App settings. Values come from the .env file first.
/// The user can also change the server URL in Settings,
/// and that saved value wins over .env.
class AppConfig {
  static const _serverUrlKey = 'server_url_override';

  static String get _envServerUrl =>
      (dotenv.env['SERVER_URL'] ?? 'http://localhost:8000').trim();

  static String get apiKey => (dotenv.env['API_KEY'] ?? '').trim();

  /// The server address the app should use right now.
  static Future<String> serverUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_serverUrlKey);
    if (saved != null && saved.trim().isNotEmpty) return saved.trim();
    return _envServerUrl;
  }

  /// Save a new server address from the Settings screen.
  /// Pass an empty string to go back to the .env value.
  static Future<void> saveServerUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    if (url.trim().isEmpty) {
      await prefs.remove(_serverUrlKey);
    } else {
      await prefs.setString(_serverUrlKey, url.trim());
    }
  }

  /// Remove a trailing slash so we can safely add /api/... paths.
  static String cleanBase(String url) {
    var u = url.trim();
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    return u;
  }
}
