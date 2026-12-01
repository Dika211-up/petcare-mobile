import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare_mobile_app/customer/profil/riwayat_screen.dart';
import 'package:petcare_mobile_app/customer/konsultasi/chat_screen.dart';

Map<String, Object?> booking(String status, {bool offline = false}) => {
  'id': 1,
  'status': status,
  'pet': {'name': 'Milo'},
  'service': {
    'title': offline ? 'Konsultasi Offline' : 'Konsultasi Online',
    'category': offline ? 'kesehatan' : 'konsultasi',
    'price': 80000,
  },
  'booking_date': '2026-11-09',
  'booking_time': '10:00',
  'total_price': 80000,
  'konsultasi_result': status == 'Selesai'
      ? <String, Object?>{
          'diagnosa': 'Diagnosis test',
          'resep': 'Resep test',
          'instruksi': 'Instruksi test',
        }
      : null,
};

void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({'auth_token': 'test-only'}),
  );

  for (final statusCode in [200, 409, 500]) {
    testWidgets('Cancellation reflects server result $statusCode', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var posts = 0;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(const MaterialApp(home: RiwayatScreen()));
          await tester.pumpAndSettle();
          expect(find.text('Terjadwal'), findsOneWidget);
          await tester.tap(find.byIcon(Icons.delete_forever_rounded));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Ya, Batalkan'));
          await tester.pumpAndSettle();
          expect(posts, 1);
          if (statusCode == 200) {
            expect(
              find.text('Pemesanan dibatalkan dengan sukses.'),
              findsOneWidget,
            );
            await tester.tap(find.text('Selesai'));
            await tester.pumpAndSettle();
            expect(find.text('Dibatalkan'), findsOneWidget);
          } else {
            expect(find.text('Terjadwal'), findsOneWidget);
            expect(
              find.text('Pemesanan dibatalkan dengan sukses.'),
              findsNothing,
            );
            expect(
              find.text(
                statusCode == 409
                    ? 'Konsultasi sudah selesai.'
                    : 'Server gagal.',
              ),
              findsOneWidget,
            );
          }
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient((request) async {
          if (request.method == 'POST') {
            posts++;
            return http.Response(
              jsonEncode({
                'message': statusCode == 409
                    ? 'Konsultasi sudah selesai.'
                    : 'Server gagal.',
              }),
              statusCode,
            );
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [booking('Terjadwal')],
            }),
            200,
          );
        }),
      );
    });
  }

  testWidgets(
    'Completed consultation moves to completed tab with medical results',
    (tester) async {
      await http.runWithClient(
        () async {
          await tester.pumpWidget(const MaterialApp(home: RiwayatScreen()));
          await tester.pumpAndSettle();
          expect(find.text('Konsultasi Online'), findsNothing);
          await tester.tap(find.text('Selesai'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Detail Resi'));
          await tester.pumpAndSettle();
          expect(find.text('Diagnosis test'), findsOneWidget);
          expect(find.text('Resep test'), findsOneWidget);
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient(
          (_) async => http.Response(
            jsonEncode({
              'success': true,
              'data': [booking('Selesai')],
            }),
            200,
          ),
        ),
      );
    },
  );

  for (final resultMode in ['complete', 'no_prescription', 'unlinked']) {
    testWidgets('Offline receipt medical result: $resultMode', (tester) async {
      final item = booking('Selesai', offline: true);
      if (resultMode == 'unlinked') {
        item['konsultasi_result'] = null;
      } else if (resultMode == 'no_prescription') {
        (item['konsultasi_result'] as Map)['resep'] = null;
      }
      await http.runWithClient(
        () async {
          await tester.pumpWidget(const MaterialApp(home: RiwayatScreen()));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Selesai'));
          await tester.pumpAndSettle();
          expect(find.text('Konsultasi Offline'), findsOneWidget);
          await tester.tap(find.text('Detail Resi'));
          await tester.pumpAndSettle();
          expect(
            find.text('Diagnosis test'),
            resultMode == 'unlinked' ? findsNothing : findsOneWidget,
          );
          expect(
            find.text('Instruksi test'),
            resultMode == 'unlinked' ? findsNothing : findsOneWidget,
          );
          expect(
            find.text('Resep test'),
            resultMode == 'complete' ? findsOneWidget : findsNothing,
          );
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient(
          (_) async => http.Response(
            jsonEncode({
              'success': true,
              'data': [item],
            }),
            200,
          ),
        ),
      );
    });
  }

  testWidgets('Cancelled chat disables input and does not claim time expired', (
    tester,
  ) async {
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          const MaterialApp(
            home: ChatScreen(
              konsultasiId: 1,
              doctorName: 'Dokter Test',
              doctorEmoji: 'D',
              specialist: 'Umum',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsNothing);
        expect(find.text('Sesi konsultasi telah dibatalkan.'), findsWidgets);
        expect(
          find.textContaining('Waktu chat 30 menit telah habis'),
          findsNothing,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      },
      () => MockClient(
        (_) async => http.Response(
          '{"message":"Sesi konsultasi telah dibatalkan."}',
          409,
        ),
      ),
    );
  });

  testWidgets('Delayed polling response cannot reopen cancelled chat', (
    tester,
  ) async {
    final olderResponse = Completer<http.Response>();
    var requests = 0;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          const MaterialApp(
            home: ChatScreen(
              konsultasiId: 1,
              doctorName: 'Dokter Test',
              doctorEmoji: 'D',
              specialist: 'Umum',
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 3));
        await tester.pump();
        expect(requests, 1); // Polling is now single-flight until timeout.
        await tester.pump(const Duration(seconds: 3));
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        expect(requests, greaterThanOrEqualTo(2));
        olderResponse.complete(
          http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'status_queue': 'Terhubung',
                'connected_at': '2026-11-09T10:00:00Z',
                'chat_history': [],
              },
            }),
            200,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsNothing);
        expect(find.text('Sesi konsultasi telah dibatalkan.'), findsWidgets);
        await tester.pumpWidget(const SizedBox.shrink());
      },
      () => MockClient((_) {
        requests++;
        return requests == 1
            ? olderResponse.future
            : Future.value(http.Response('{}', 409));
      }),
    );
  });
}
