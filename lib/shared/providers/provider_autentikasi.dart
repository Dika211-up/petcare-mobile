import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare_mobile_app/shared/app_utils.dart';
import 'package:petcare_mobile_app/shared/konfigurasi_api.dart';

class ProviderAutentikasi extends ChangeNotifier {
  String _namaUser = 'Andi Pratama';
  String _emailUser = 'andi.pratama@email.com';
  String _avatarUser = '👤';
  int _jumlahKunjungan = 0;
  String _memberSejak = 'Juni 2026';
  bool _isLoading = false;

  String get namaUser => _namaUser;
  String get emailUser => _emailUser;
  String get avatarUser => _avatarUser;
  int get jumlahKunjungan => _jumlahKunjungan;
  String get memberSejak => _memberSejak;
  bool get isLoading => _isLoading;

  ProviderAutentikasi() {
    _muatDataLokal();
  }

  Future<void> _muatDataLokal() async {
    final prefs = await SharedPreferences.getInstance();
    _namaUser = prefs.getString('user_name') ?? 'Andi Pratama';
    _emailUser = prefs.getString('user_email') ?? 'andi.pratama@email.com';
    _avatarUser = prefs.getString('user_avatar') ?? '👤';
    notifyListeners();
  }

  Future<void> ambilDataProfil() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) {
        _isLoading = false;
        notifyListeners();
        return;
      }

      // 1. Ambil Info Profil
      final profilResponse = await http
          .get(
            Uri.parse('${KonfigurasiApi.baseUrl}/profile'),
            headers: KonfigurasiApi.authHeaders(token),
          )
          .timeout(const Duration(seconds: 5));

      if (profilResponse.statusCode == 200) {
        final data = jsonDecode(profilResponse.body);
        if (data['success'] == true && data['data'] != null) {
          final user = data['data'];
          _namaUser = user['name'] ?? _namaUser;
          _emailUser = user['email'] ?? _emailUser;
          _avatarUser = user['avatar'] ?? _avatarUser;

          // Format "member sejak" menggunakan helper dari app_utils.dart
          final createdAt = user['created_at'];
          if (createdAt != null) {
            try {
              final d = DateTime.parse(createdAt.toString());
              _memberSejak = formatBulanTahunId(d);
            } catch (_) {}
          }

          // Update cache lokal
          await prefs.setString('user_name', _namaUser);
          await prefs.setString('user_email', _emailUser);
          await prefs.setString('user_avatar', _avatarUser);
        }
      }

      // 2. Ambil Jumlah Kunjungan
      final bookingResponse = await http
          .get(
            Uri.parse('${KonfigurasiApi.baseUrl}/bookings/my'),
            headers: KonfigurasiApi.authHeaders(token),
          )
          .timeout(const Duration(seconds: 5));

      if (bookingResponse.statusCode == 200) {
        final data = jsonDecode(bookingResponse.body);
        if (data['success'] == true && data['data'] is List) {
          _jumlahKunjungan = (data['data'] as List).length;
        }
      }
    } catch (e) {
      debugPrint('Error ambil data profil di provider: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateProfilLokal(
    String nama,
    String email,
    String avatar,
  ) async {
    _namaUser = nama;
    _emailUser = email;
    _avatarUser = avatar;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', nama);
    await prefs.setString('user_email', email);
    await prefs.setString('user_avatar', avatar);

    notifyListeners();
  }
}
