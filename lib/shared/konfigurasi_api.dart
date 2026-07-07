import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';

class KonfigurasiApi {
  // ─── Konfigurasi URL ───────────────────────────────────────────────────────
  //
  // MODE LOKAL  :
  // static const String _ipLokal = '10.0.2.2'; // Emulator Android
  // static const String _ipLokal = '192.168.0.9'; // Device fisik (IP laptop)
  // static const String _port = '8000';

  // static String get baseUrl {
  //  if (kIsWeb) return 'http://localhost:$_port/api';
  //  if (Platform.isAndroid) return 'http://$_ipLokal:$_port/api';
  //  return 'http://localhost:$_port/api'; // iOS simulator / desktop
  // }

  // MODE PRODUKSI :
  static const String baseUrl =
      'https://web-production-6a4a9.up.railway.app/api';

  // ─── HTTP Helpers ──────────────────────────────────────────────────────────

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
