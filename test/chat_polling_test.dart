import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare_mobile_app/customer/konsultasi/chat_screen.dart';
import 'package:petcare_mobile_app/customer/konsultasi/konsultasi_online_screen.dart';

http.Response session({
  String status = 'Terhubung',
  List<String> messages = const [],
}) => http.Response(
  jsonEncode({
    'success': true,
    'data': {
      'status_queue': status,
      'connected_at': '2026-11-09T10:00:00Z',
      'diagnosa': 'Hasil final',
      'resep': 'Resep final',
      'chat_history': messages
          .map((text) => {'sender': 'customer', 'message': text})
          .toList(),
    },
  }),
  200,
);
const chat = ChatScreen(
  konsultasiId: 1,
  doctorName: 'Dokter',
  doctorEmoji: 'D',
  specialist: 'Umum',
);
Future<void> render(WidgetTester tester) async {
  await tester.pumpWidget(const MaterialApp(home: chat));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  for (final (code, message) in [
    (401, 'Login sudah berakhir'),
    (403, 'Sesi belum dapat diakses'),
    (404, 'Sesi konsultasi tidak ditemukan'),
  ]) {
    testWidgets(
      'Access error $code is distinguished from a connection failure',
      (tester) async {
        SharedPreferences.setMockInitialValues({'auth_token': 'fixture'});
        await http.runWithClient(() async {
          await tester.pumpWidget(const MaterialApp(home: chat));
          await tester.pump();
          expect(find.textContaining(message), findsOneWidget);
          expect(find.textContaining('Chat belum diperbarui'), findsNothing);
          await tester.pumpWidget(const SizedBox());
        }, () => MockClient((_) async => http.Response('{}', code)));
      },
    );
  }
  setUp(
    () => SharedPreferences.setMockInitialValues({'auth_token': 'test-only'}),
  );

  testWidgets(
    'One poll at a time; timeout recovers; late response cannot replace current history',
    (tester) async {
      final delayed = Completer<http.Response>();
      var gets = 0;
      await http.runWithClient(
        () async {
          await render(tester);
          await tester.pump(const Duration(seconds: 4));
          expect(gets, 1);
          await tester.pump(const Duration(seconds: 1));
          await tester.pump();
          expect(find.textContaining('Chat belum diperbarui'), findsOneWidget);
          await tester.pump(const Duration(seconds: 2));
          await tester.pump();
          expect(find.text('Pesan terbaru'), findsOneWidget);
          delayed.complete(session(messages: ['Pesan lama']));
          await tester.pump();
          expect(find.text('Pesan lama'), findsNothing);
          expect(find.text('Pesan terbaru'), findsOneWidget);
          await tester.pumpWidget(const SizedBox());
          final before = gets;
          await tester.pump(const Duration(seconds: 10));
          expect(gets, before);
        },
        () => MockClient(
          (_) => ++gets == 1
              ? delayed.future
              : Future.value(session(messages: ['Pesan terbaru'])),
        ),
      );
    },
  );

  testWidgets(
    'Failed send keeps draft and reports uncertainty; double submit makes one request',
    (tester) async {
      final send = Completer<http.Response>();
      var sends = 0;
      await http.runWithClient(
        () async {
          await render(tester);
          await tester.enterText(find.byType(TextField), 'Draf tetap ada');
          await tester.testTextInput.receiveAction(TextInputAction.done);
          await tester.testTextInput.receiveAction(TextInputAction.done);
          await tester.pump();
          expect(sends, 1);
          send.completeError(Exception('offline'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(
            tester.widget<TextField>(find.byType(TextField)).controller!.text,
            'Draf tetap ada',
          );
          expect(
            find.textContaining('Pengiriman belum terkonfirmasi'),
            findsOneWidget,
          );
          expect(
            find.text('Draf tetap ada'),
            findsOneWidget,
          ); // Input only, no sent bubble.
          await tester.pumpWidget(const SizedBox());
        },
        () => MockClient((request) {
          if (request.method == 'POST') {
            sends++;
            return send.future;
          }
          return Future.value(session());
        }),
      );
    },
  );

  testWidgets(
    'Poll from before send is ignored; completed session stays closed',
    (tester) async {
      final oldPoll = Completer<http.Response>();
      var gets = 0;
      var completed = false;
      await http.runWithClient(
        () async {
          await render(tester);
          await tester.pump(const Duration(seconds: 2));
          await tester.enterText(find.byType(TextField), 'Terkirim');
          await tester.testTextInput.receiveAction(TextInputAction.done);
          await tester.pump();
          oldPoll.complete(session(messages: ['Respons sebelum kirim']));
          await tester.pump();
          expect(find.text('Respons sebelum kirim'), findsNothing);
          await tester.pump(const Duration(seconds: 2));
          await tester.pump();
          expect(find.text('Hasil final'), findsOneWidget);
          expect(find.byType(TextField), findsNothing);
          final before = gets;
          await tester.pump(const Duration(seconds: 8));
          expect(gets, before);
          await tester.pumpWidget(const SizedBox());
        },
        () => MockClient((request) {
          if (request.method == 'POST') {
            completed = true;
            return Future.value(http.Response('{}', 200));
          }
          gets++;
          if (gets == 2) return oldPoll.future;
          return Future.value(
            session(status: completed ? 'Selesai' : 'Terhubung'),
          );
        }),
      );
    },
  );

  testWidgets('Polling pauses in background and under another route', (
    tester,
  ) async {
    var gets = 0;
    await http.runWithClient(
      () async {
        await render(tester);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        final before = gets;
        await tester.pump(const Duration(seconds: 10));
        expect(gets, before);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(gets, greaterThan(before));
        final navigator = tester.state<NavigatorState>(find.byType(Navigator));
        unawaited(
          navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('Other page')),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final covered = gets;
        await tester.pump(const Duration(seconds: 8));
        expect(gets, covered);
        navigator.pop();
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 2));
        expect(gets, greaterThan(covered));
        await tester.pumpWidget(const SizedBox());
      },
      () => MockClient((_) async {
        gets++;
        return session();
      }),
    );
  });

  testWidgets(
    'Null doctor fields do not crash entering chat from session list',
    (tester) async {
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            const MaterialApp(home: KonsultasiOnlineScreen()),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Masuk ke Ruang Chat'));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(find.byType(ChatScreen), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith('/konsultasi')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 1,
                    'status_queue': 'Antrean ke-1',
                    'doctor': {
                      'user': {'name': null},
                      'emoji': null,
                      'specialist': null,
                    },
                    'booking': null,
                  },
                ],
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/konsultasi/1')) {
            return session(status: 'Antrean ke-1');
          }
          return http.Response('{"success":true,"data":[]}', 200);
        }),
      );
    },
  );
}
