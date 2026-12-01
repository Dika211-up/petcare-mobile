import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare_mobile_app/auth/forgot_password_screen.dart';
import 'package:petcare_mobile_app/customer/profil/pengaturan_screen.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('Recovery is unavailable with no reset form ($brightness)', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ForgotPasswordScreen(),
                  ),
                ),
                child: const Text('Login page'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Login page'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Pemulihan kata sandi mandiri belum tersedia'),
        findsOneWidget,
      );
      expect(find.byType(TextFormField), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Reset Kata Sandi'), findsNothing);
      expect(find.text('Reset Berhasil!'), findsNothing);

      await tester.tap(find.text('Kembali ke Login'));
      await tester.pumpAndSettle();
      expect(find.text('Login page'), findsOneWidget);
      expect(find.byType(ForgotPasswordScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Settings does not claim an unperformed password change', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: PengaturanScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ganti Kata Sandi'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'original-test-password');
    await tester.enterText(fields.at(1), 'replacement-test-password');
    await tester.enterText(fields.at(2), 'replacement-test-password');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Perubahan kata sandi belum tersedia. Kata sandi Anda tidak diubah.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('berhasil diperbarui'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
