import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare_mobile_app/customer/customer_home.dart';
import 'package:petcare_mobile_app/customer/profil/notifikasi_screen.dart';
import 'package:petcare_mobile_app/customer/profil/riwayat_screen.dart';
import 'booking_status_test.dart' show booking;

http.Response ok(Object data) =>
    http.Response(jsonEncode({'success': true, 'data': data}), 200);

void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({'auth_token': 'ux-test'}),
  );

  testWidgets('Home keeps pets during refresh, reports failure and retries', (
    tester,
  ) async {
    var calls = 0;
    final pending = Completer<http.Response>();
    await http.runWithClient(
      () async {
        await tester.pumpWidget(const MaterialApp(home: CustomerHome()));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Milo UX'), findsOneWidget);
        final refresh = tester
            .widget<RefreshIndicator>(find.byType(RefreshIndicator))
            .onRefresh;
        final future = refresh();
        await tester.pump();
        expect(find.text('Milo UX'), findsOneWidget);
        await refresh(); // In-flight GET must be coalesced.
        expect(calls, 2);
        pending.complete(http.Response('{}', 500));
        await tester.pump();
        await future;
        await tester.pump();
        expect(find.text('Milo UX'), findsOneWidget);
        expect(
          find.textContaining('Data hewan gagal diperbarui'),
          findsOneWidget,
        );
        await tester.tap(find.text('Coba lagi'));
        await tester.pump();
        expect(calls, 3);
        expect(
          find.textContaining('Data hewan gagal diperbarui'),
          findsNothing,
        );
        await tester.pumpWidget(const SizedBox());
      },
      () => MockClient((request) async {
        if (request.url.path.endsWith('/pets')) {
          calls++;
          if (calls == 2) return pending.future;
          return ok([
            {'id': 1, 'name': 'Milo UX', 'breed': 'Kucing', 'age': '2'},
          ]);
        }
        return ok([]);
      }),
    );
  });

  testWidgets(
    'History failure is not an empty result, retry restores booking',
    (tester) async {
      var calls = 0;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(const MaterialApp(home: RiwayatScreen()));
          await tester.pumpAndSettle();
          expect(
            find.textContaining('Riwayat gagal diperbarui'),
            findsOneWidget,
          );
          await tester.tap(find.text('Coba lagi'));
          await tester.pumpAndSettle();
          expect(find.text('Peliharaan: Milo'), findsOneWidget);
          expect(find.textContaining('Riwayat gagal diperbarui'), findsNothing);
          await tester.pumpWidget(const SizedBox());
        },
        () => MockClient(
          (_) async => ++calls == 1
              ? http.Response('{}', 503)
              : ok([booking('Terjadwal')]),
        ),
      );
    },
  );

  testWidgets('Notifications retain content during refresh and error', (
    tester,
  ) async {
    var calls = 0;
    final pending = Completer<http.Response>();
    await http.runWithClient(
      () async {
        await tester.pumpWidget(const MaterialApp(home: NotifikasiScreen()));
        await tester.pumpAndSettle();
        expect(find.text('Booking terjadwal'), findsOneWidget);
        await tester.tap(find.byTooltip('Perbarui notifikasi'));
        await tester.pump();
        expect(find.text('Booking terjadwal'), findsOneWidget);
        pending.complete(http.Response('{}', 500));
        await tester.pumpAndSettle();
        expect(find.text('Booking terjadwal'), findsOneWidget);
        expect(
          find.textContaining('Notifikasi gagal diperbarui'),
          findsOneWidget,
        );
        await tester.pumpWidget(const SizedBox());
      },
      () => MockClient((_) async {
        if (++calls > 1) return pending.future;
        return ok([
          {
            'id': 1,
            'title': 'Booking terjadwal',
            'message': 'Fixture',
            'type': 'booking',
            'is_read': true,
          },
        ]);
      }),
    );
  });
}
