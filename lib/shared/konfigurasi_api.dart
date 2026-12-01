import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class KonfigurasiApi {
  static String get baseUrl {
    final host = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : 'localhost';
    return 'http://$host:8000/api';
  }

  /// Header HTTP standar dengan Authorization Bearer token.
  static Map<String, String> authHeaders(String token) => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'Authorization': 'Bearer $token',
  };

  /// Ambil auth token dari SharedPreferences.
  /// Mengembalikan null jika user belum login.
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }
}
