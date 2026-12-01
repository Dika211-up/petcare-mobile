import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare_mobile_app/customer/layanan/form_booking.dart';
import 'package:petcare_mobile_app/shared/app_motion.dart';
import 'booking_price_test.dart'
    show catalogueResponse, jsonResponse, price, tapText;

void main() {
  testWidgets(
    'Booking draft survives route push/pop and reaches the same quote',
    (tester) async {
      SharedPreferences.setMockInitialValues({'auth_token': 'ux-test'});
      tester.view.physicalSize = const Size(1000, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Map<String, dynamic>? quoted;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(
                pageTransitionsTheme: const PageTransitionsTheme(
                  builders: {
                    TargetPlatform.android: AppPageTransitionsBuilder(),
                  },
                ),
              ),
              home: const FormBookingScreen(
                serviceTitle: 'Grooming Biasa',
                serviceCategory: 'grooming',
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tapText(tester, 'Lanjutkan');
          await tapText(tester, '10:00');
          await tapText(tester, 'Lanjutkan');
          await tapText(tester, 'Milo');
          final notes = find.byType(TextField).first;
          await tester.ensureVisible(notes);
          await tester.enterText(notes, 'Milo takut pengering');
          final state = tester.state(find.byType(FormBookingScreen));
          final context = tester.element(find.byType(FormBookingScreen));
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  Scaffold(appBar: AppBar(), body: const Text('Detail')),
            ),
          );
          await tester.pumpAndSettle();
          await tester.pageBack();
          await tester.pumpAndSettle();
          expect(tester.state(find.byType(FormBookingScreen)), same(state));
          expect(find.text('Milo takut pengering'), findsOneWidget);
          await tapText(tester, 'Lanjutkan');
          expect(quoted!['notes'], contains('Milo takut pengering'));
          expect(find.textContaining('Milo'), findsWidgets);
          expect(quoted!['service_id'], 1);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith('/home')) return catalogueResponse();
          if (request.url.path.endsWith('/pets')) {
            return jsonResponse({
              'success': true,
              'data': [
                {'id': 1, 'name': 'Milo'},
              ],
            });
          }
          if (request.url.path.endsWith('/quote')) {
            quoted = jsonDecode(request.body);
            return jsonResponse({'success': true, 'data': price(80000)});
          }
          throw StateError('Unexpected request ${request.url.path}');
        }),
      );
    },
  );
}
