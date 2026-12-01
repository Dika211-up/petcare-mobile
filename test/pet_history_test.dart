import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare_mobile_app/shared/providers/provider_hewan.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Blocked pet deletion exposes history protection message without removing pet',
    () async {
      SharedPreferences.setMockInitialValues({'auth_token': 'fixture'});
      const message =
          'Hewan memiliki booking atau riwayat layanan dan tidak dapat dihapus. Riwayat tetap disimpan.';
      await http.runWithClient(
        () async {
          final provider = ProviderHewan();
          expect(await provider.hapusHewan('1'), false);
          expect(provider.deleteError, message);
          expect(provider.isLoading, false);
          provider.dispose();
        },
        () => MockClient((request) async {
          expect(request.method, 'DELETE');
          return http.Response(
            jsonEncode({'success': false, 'message': message}),
            409,
          );
        }),
      );
    },
  );
}
