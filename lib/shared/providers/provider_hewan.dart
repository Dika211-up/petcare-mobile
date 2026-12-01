import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:petcare_mobile_app/shared/konfigurasi_api.dart';

class HewanPeliharaan {
  final String id;
  final String nama;
  final String emoji;
  final String tipe;
  final String ras;
  final String umur;
  final String jenisKelamin;
  final String berat;
  final String alergi;

  HewanPeliharaan({
    required this.id,
    required this.nama,
    required this.emoji,
    required this.tipe,
    required this.ras,
    required this.umur,
    required this.jenisKelamin,
    required this.berat,
    required this.alergi,
  });
}

class ProviderHewan extends ChangeNotifier {
  List<HewanPeliharaan> _daftarHewan = [];
  bool _isLoading = false;
  String? deleteError;

  List<HewanPeliharaan> get daftarHewan => _daftarHewan;
  bool get isLoading => _isLoading;
  int get jumlahHewan => _daftarHewan.length;

  Future<void> ambilDaftarHewan() async {
    _isLoading = true;
    notifyListeners();

    try {
      final token = await KonfigurasiApi.getToken();
      if (token == null) {
        _isLoading = false;
        notifyListeners();
        return;
      }

      final response = await http
          .get(
            Uri.parse('${KonfigurasiApi.baseUrl}/pets'),
            headers: KonfigurasiApi.authHeaders(token),
          )
          .timeout(const Duration(seconds: 7));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          final List<dynamic> list = data['data'];
          _daftarHewan = list.map((item) {
            String typeEmoji = item['emoji'] ?? '🐱';
            String typeLabel = 'Kucing';
            if (typeEmoji == '🐶') typeLabel = 'Anjing';
            if (typeEmoji == '🐰') typeLabel = 'Kelinci';
            if (typeEmoji == '🐦') typeLabel = 'Burung';

            return HewanPeliharaan(
              id: item['id'].toString(),
              nama: item['name'] ?? '',
              emoji: typeEmoji,
              tipe: typeLabel,
              ras: item['breed'] ?? '',
              umur: item['age'] ?? '',
              jenisKelamin: item['gender'] ?? 'Jantan',
              berat: item['weight'] ?? 'Unknown',
              alergi: item['allergies'] ?? 'Tidak ada',
            );
          }).toList();
        }
      }
    } catch (e) {
      debugPrint('Error ambil daftar hewan di provider: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> tambahHewan({
    required String nama,
    required String emoji,
    required String ras,
    required String umur,
    required String jenisKelamin,
    required String berat,
    required String alergi,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final token = await KonfigurasiApi.getToken();
      if (token == null) return false;

      final response = await http
          .post(
            Uri.parse('${KonfigurasiApi.baseUrl}/pets'),
            headers: KonfigurasiApi.authHeaders(token),
            body: jsonEncode({
              'name': nama,
              'emoji': emoji,
              'breed': ras,
              'age': umur,
              'gender': jenisKelamin,
              'weight': berat,
              'allergies': alergi,
            }),
          )
          .timeout(const Duration(seconds: 7));

      final resData = jsonDecode(response.body);
      if (response.statusCode == 201 && resData['success'] == true) {
        await ambilDaftarHewan(); // Refresh daftar hewan secara otomatis
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error tambah hewan di provider: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> hapusHewan(String id) async {
    deleteError = null;
    _isLoading = true;
    notifyListeners();

    try {
      final token = await KonfigurasiApi.getToken();
      if (token == null) return false;

      final response = await http
          .delete(
            Uri.parse('${KonfigurasiApi.baseUrl}/pets/$id'),
            headers: KonfigurasiApi.authHeaders(token),
          )
          .timeout(const Duration(seconds: 7));

      final resData = jsonDecode(response.body);
      if (response.statusCode == 200 && resData['success'] == true) {
        await ambilDaftarHewan(); // Refresh daftar hewan secara otomatis
        return true;
      }
      if (response.statusCode == 409 && resData['message'] is String) {
        deleteError = resData['message'] as String;
      }
      return false;
    } catch (e) {
      debugPrint('Error hapus hewan di provider: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
