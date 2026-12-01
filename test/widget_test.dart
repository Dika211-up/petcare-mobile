import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare_mobile_app/main.dart';
import 'package:petcare_mobile_app/auth/welcome_screen.dart';
import 'package:petcare_mobile_app/auth/login_screen.dart';

void main() {
  testWidgets('Signed-out customer reaches welcome and login from splash', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'remember_me': false,
      'auth_token': 'stale-test-token',
    });
    await tester.pumpWidget(const MyApp());
    expect(find.text('PET CARE'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getString('auth_token'), isNull);
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Alamat Email'), findsOneWidget);
    expect(find.text('Kata Sandi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
