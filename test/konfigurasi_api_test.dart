import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare_mobile_app/shared/konfigurasi_api.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('Android emulator uses its host alias; web always uses localhost', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(
      KonfigurasiApi.baseUrl,
      kIsWeb ? 'http://localhost:8000/api' : 'http://10.0.2.2:8000/api',
    );
  });

  test('Desktop uses the local backend', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(KonfigurasiApi.baseUrl, 'http://localhost:8000/api');
  });
}
