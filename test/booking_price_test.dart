import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare_mobile_app/customer/layanan/form_booking.dart';
import 'package:petcare_mobile_app/customer/profil/riwayat_screen.dart';

final services = [
  for (final (id, title, price, category) in [
    (1, 'Grooming Biasa', 80000, 'grooming'),
    (2, 'Grooming Kutu', 120000, 'grooming'),
    (3, 'Grooming Jamur', 150000, 'grooming'),
    (4, 'Grooming Lengkap', 200000, 'grooming'),
    (5, 'Penitipan Harian', 50000, 'penitipan'),
    (7, 'Konsultasi Online', 90000, 'konsultasi'),
    (9, 'Konsultasi Offline', 95000, 'kesehatan'),
  ])
    {
      'id': id,
      'title': title,
      'price': price,
      'category': category,
      'desc': 'Test',
    },
];

http.Response jsonResponse(Object data, [int status = 200]) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json'},
);

Map<String, num> price(
  int service, {
  int days = 1,
  int food = 0,
  int delivery = 0,
}) => {
  'unit_price': service,
  'quantity': days,
  'service_total': service * days,
  'food_fee': food,
  'delivery_fee': delivery,
  'total_price': service * days + food + delivery,
};

http.Response catalogueResponse() => jsonResponse({
  'success': true,
  'data': {
    'services': services,
    'booking_fees': {'delivery': 20000, 'food_per_day': 5000},
  },
});

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({'auth_token': 'test-only'}),
  );

  for (final (title, category, expectedId, amount) in [
    ('Grooming Biasa', 'grooming', 1, 80000),
    ('Grooming Kutu', 'grooming', 2, 120000),
    ('Grooming Jamur', 'grooming', 3, 150000),
    ('Grooming Lengkap', 'grooming', 4, 200000),
    ('Penitipan Harian', 'penitipan', 5, 185000),
    ('Konsultasi Online', 'konsultasi_online', 7, 90000),
    ('Konsultasi Offline', 'konsultasi', 9, 95000),
  ]) {
    testWidgets('$title shows server quote with no admin fee', (tester) async {
      tester.view.physicalSize = const Size(1000, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Map<String, dynamic>? quoted;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            MaterialApp(
              home: FormBookingScreen(
                serviceTitle: title,
                serviceCategory: category,
              ),
            ),
          );
          await tester.pumpAndSettle();
          if (category == 'penitipan') {
            await tester.ensureVisible(find.byIcon(Icons.add_rounded));
            await tester.tap(find.byIcon(Icons.add_rounded));
            await tester.pumpAndSettle();
            await tester.tap(find.byIcon(Icons.add_rounded));
            await tester.pumpAndSettle();
          } else {
            if (category != 'grooming') await tapText(tester, 'Dokter Test');
            await tapText(tester, 'Lanjutkan');
          }
          await tapText(tester, '10:00');
          await tapText(tester, 'Lanjutkan');
          await tapText(tester, 'Milo');
          if (category == 'penitipan') {
            await tapText(tester, 'Dijemput Via Gojek');
          }
          await tapText(tester, 'Lanjutkan');
          if (category == 'penitipan') {
            await tapText(tester, 'Dari Pet Care');
            await tapText(tester, 'Lanjutkan');
            expect(quoted!['duration_days'], 3);
            expect(quoted!['delivery_option'], '0');
            expect(quoted!['notes'], contains('Makanan: Dari Pet Care'));
            expect(find.text('Biaya Makanan (Dari Pet Care)'), findsOneWidget);
          }
          expect(quoted!['service_id'], expectedId);
          final formatted = 'Rp ${amount ~/ 1000}.000';
          expect(find.text(formatted), findsWidgets);
          expect(find.text('Biaya Layanan & Admin'), findsNothing);
          expect(find.text('Bayar Sekarang'), findsOneWidget);
          await tester.pumpWidget(const SizedBox.shrink());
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
          if (request.url.path.endsWith('/doctors')) {
            return jsonResponse({
              'success': true,
              'data': [
                {'id': 1, 'name': 'Dokter Test'},
              ],
            });
          }
          if (request.url.path.endsWith('/quote')) {
            quoted = jsonDecode(request.body);
            return jsonResponse({
              'success': true,
              'data': category == 'penitipan'
                  ? price(50000, days: 3, food: 15000, delivery: 20000)
                  : price(amount),
            });
          }
          throw StateError('Unexpected request ${request.url.path}');
        }),
      );
    });
  }

  testWidgets('Catalogue failure blocks booking and offers retry', (
    tester,
  ) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(
        const MaterialApp(
          home: FormBookingScreen(
            serviceTitle: 'Grooming',
            serviceCategory: 'grooming',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Coba Lagi'), findsOneWidget);
      expect(find.text('Lanjutkan'), findsNothing);
      expect(find.text('Bayar Sekarang'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => MockClient((_) async => jsonResponse({}, 503)));
  });

  testWidgets(
    'Failed quote blocks payment; stale price requires a second confirmation',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var quoteCalls = 0;
      var bookingCalls = 0;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            const MaterialApp(
              home: FormBookingScreen(
                serviceTitle: 'Grooming Biasa',
                serviceCategory: 'grooming',
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Rp 123.000'), findsWidgets);
          await tapText(tester, 'Lanjutkan');
          await tapText(tester, '10:00');
          await tapText(tester, 'Lanjutkan');
          await tapText(tester, 'Milo');
          await tapText(tester, 'Lanjutkan');
          expect(find.text('Bayar Sekarang'), findsNothing);
          expect(bookingCalls, 0);
          await tester.pump(const Duration(seconds: 5));
          await tester.pumpAndSettle();
          await tapText(tester, 'Lanjutkan');
          expect(find.text('Rp 123.000'), findsWidgets);
          await tapText(tester, 'Bayar Sekarang');
          expect(bookingCalls, 1);
          expect(find.text('Rp 125.000'), findsWidgets);
          expect(find.text('Saya Sudah Bayar'), findsNothing);
          await tester.pump(const Duration(seconds: 5));
          await tester.pumpAndSettle();
          await tapText(tester, 'Bayar Sekarang');
          expect(bookingCalls, 2);
          expect(find.text('Saya Sudah Bayar'), findsOneWidget);
          expect(find.text('Rp 125.000'), findsWidgets);
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith('/home')) {
            return jsonResponse({
              'data': {
                'services': [
                  {...services.first, 'id': 31, 'price': 123000},
                ],
                'booking_fees': {'delivery': 20000, 'food_per_day': 5000},
              },
            });
          }
          if (request.url.path.endsWith('/pets')) {
            return jsonResponse({
              'success': true,
              'data': [
                {'id': 1, 'name': 'Milo'},
              ],
            });
          }
          final data = jsonDecode(request.body);
          expect(data['service_id'], 31);
          if (request.url.path.endsWith('/quote')) {
            quoteCalls++;
            return quoteCalls == 1
                ? jsonResponse({}, 503)
                : jsonResponse({'data': price(123000)});
          }
          bookingCalls++;
          expect(
            data['expected_total_price'],
            bookingCalls == 1 ? 123000 : 125000,
          );
          return bookingCalls == 1
              ? jsonResponse({
                  'message':
                      'Harga berubah. Periksa total terbaru sebelum memesan.',
                  'price_breakdown': price(125000),
                }, 409)
              : jsonResponse({
                  'success': true,
                  'data': {'id': 1, 'price_breakdown': price(125000)},
                }, 201);
        }),
      );
    },
  );

  testWidgets('Receipt keeps stored components after catalogue price changes', (
    tester,
  ) async {
    await http.runWithClient(
      () async {
        await tester.pumpWidget(const MaterialApp(home: RiwayatScreen()));
        await tester.pumpAndSettle();
        await tapText(tester, 'Selesai');
        await tapText(tester, 'Detail Resi');
        expect(find.text('Rp 185.000'), findsWidgets);
        expect(find.text('Rp 150.000'), findsOneWidget);
        expect(find.text('Rp 15.000'), findsOneWidget);
        expect(find.text('Rp 20.000'), findsOneWidget);
        expect(find.text('Rp 70.000'), findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
      },
      () => MockClient(
        (_) async => jsonResponse({
          'success': true,
          'data': [
            {
              'id': 1,
              'status': 'Selesai',
              'pet': {'name': 'Milo'},
              'service': {
                'title': 'Penitipan Harian',
                'category': 'penitipan',
                'price': 70000,
              },
              'booking_date': '2026-11-09',
              'booking_time': '10:00',
              'total_price': 185000,
              'price_breakdown': price(
                50000,
                days: 3,
                food: 15000,
                delivery: 20000,
              ),
            },
          ],
        }),
      ),
    );
  });
}
