import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare_mobile_app/main_navigation.dart';
import 'package:petcare_mobile_app/customer/customer_home.dart';
import 'package:petcare_mobile_app/customer/profil/riwayat_screen.dart';
import 'package:petcare_mobile_app/customer/profil/profil_screen.dart';
import 'package:petcare_mobile_app/customer/monitoring/monitoring_page.dart';
import 'package:petcare_mobile_app/shared/providers/provider_autentikasi.dart';
import 'package:petcare_mobile_app/shared/providers/provider_hewan.dart';

void main() {
  testWidgets(
    'Hidden monitoring pauses polling and small bottom bar remains usable',
    (tester) async {
      SharedPreferences.setMockInitialValues({'auth_token': 'ux-test'});
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var polls = 0;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(
            const MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(
                  disableAnimations: true,
                  textScaler: TextScaler.linear(1.3),
                ),
                child: MainNavigation(initialIndex: 2),
              ),
            ),
          );
          await tester.pump(const Duration(seconds: 1));
          final monitor = tester.state(find.byType(MonitoringPage));
          expect(polls, 1);
          await tester.tap(find.byTooltip('Riwayat'));
          await tester.pump();
          await tester.pump(const Duration(seconds: 6));
          expect(polls, 1);
          await tester.tap(find.byTooltip('Monitoring'));
          await tester.pump();
          await tester.pump(const Duration(seconds: 3));
          expect(polls, 2);
          expect(tester.state(find.byType(MonitoringPage)), same(monitor));
          await tester.pumpWidget(const SizedBox());
        },
        () => MockClient((request) async {
          if (request.url.path.endsWith('/monitoring/active')) polls++;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [],
              'has_active_boarding': false,
            }),
            200,
          );
        }),
      );
    },
  );

  testWidgets('Tabs mount lazily and preserve history selection on return', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'auth_token': 'ux-test'});
    final requests = <String>[];
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => ProviderAutentikasi()),
              ChangeNotifierProvider(create: (_) => ProviderHewan()),
            ],
            child: const MaterialApp(home: MainNavigation()),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        final home = tester.state(find.byType(CustomerHome));
        expect(find.byType(ProfilScreen, skipOffstage: false), findsNothing);
        await tester.tap(find.byTooltip('Riwayat'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        final history = tester.state(find.byType(RiwayatScreen));
        await tester.tap(find.text('Selesai'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.widget<TabBar>(find.byType(TabBar)).controller!.index, 1);
        await tester.tap(find.byTooltip('Beranda'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(tester.state(find.byType(CustomerHome)), same(home));
        await tester.tap(find.byTooltip('Riwayat'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(tester.state(find.byType(RiwayatScreen)), same(history));
        expect(tester.widget<TabBar>(find.byType(TabBar)).controller!.index, 1);
        final count = requests.length;
        await tester.tap(find.byTooltip('Riwayat'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(requests.length, count);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      },
      () => MockClient((request) async {
        requests.add(request.url.path);
        return http.Response(jsonEncode({'success': true, 'data': []}), 200);
      }),
    );
  });
}
