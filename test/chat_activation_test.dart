import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare_mobile_app/customer/konsultasi/chat_screen.dart';

void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({'auth_token': 'test-only'}),
  );
  for (final status in [
    'Antrean ke-1',
    'Terhubung',
    'Menunggu Diagnosa',
    'Selesai',
  ]) {
    testWidgets('Chat input follows server activation: $status', (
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
          // The queue spinner intentionally keeps animating while waiting.
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.text('Keluhan awal Milo'), findsOneWidget);
          expect(
            find.byType(TextField),
            status == 'Terhubung' ? findsOneWidget : findsNothing,
          );
          if (status.startsWith('Antrean')) {
            expect(
              find.text('Menunggu dokter membuka sesi konsultasi.'),
              findsWidgets,
            );
            expect(
              find.textContaining('Waktu chat 30 menit telah habis'),
              findsNothing,
            );
          }
          if (status == 'Menunggu Diagnosa') {
            expect(
              find.textContaining('Waktu chat 30 menit telah habis'),
              findsWidgets,
            );
          }
          if (status == 'Selesai') {
            expect(find.text('Hasil pemeriksaan'), findsOneWidget);
          }
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient(
          (_) async => http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'status_queue': status,
                'connected_at': status.startsWith('Antrean')
                    ? null
                    : '2026-11-09T10:00:00+00:00',
                'diagnosa': 'Hasil pemeriksaan',
                'resep': 'Resep',
                'chat_history': [
                  {
                    'sender': 'customer',
                    'message': 'Keluhan awal Milo',
                    'timestamp': '2026-11-09T09:00:00Z',
                  },
                ],
              },
            }),
            200,
          ),
        ),
      );
    });
  }

  testWidgets(
    'Expiry during send keeps draft and does not display rejected message as sent',
    (tester) async {
      var expired = false;
      var sends = 0;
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
          await tester.enterText(
            find.byType(TextField),
            'Pesan melewati batas',
          );
          await tester.testTextInput.receiveAction(TextInputAction.done);
          await tester.pumpAndSettle();
          expect(sends, 1);
          expect(find.byType(TextField), findsNothing);
          expect(find.text('Pesan melewati batas'), findsNothing);
          expect(
            find.text('Sesi chat telah berakhir (maksimal 30 menit).'),
            findsOneWidget,
          );
          await tester.pumpWidget(const SizedBox.shrink());
        },
        () => MockClient((request) async {
          if (request.method == 'POST') {
            sends++;
            expired = true;
            return http.Response(
              '{"message":"Sesi chat telah berakhir (maksimal 30 menit)."}',
              403,
            );
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'status_queue': expired ? 'Menunggu Diagnosa' : 'Terhubung',
                'connected_at': '2026-11-09T10:00:00+00:00',
                'chat_history': [],
              },
            }),
            200,
          );
        }),
      );
    },
  );
}
