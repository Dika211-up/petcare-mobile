import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:petcare_mobile_app/customer/customer_home.dart';
import 'package:petcare_mobile_app/main_navigation.dart';
import 'package:petcare_mobile_app/shared/animated_fade_in.dart';
import 'package:petcare_mobile_app/shared/app_theme.dart';

void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({'auth_token': 'ux-only'}),
  );

  Future<void> fixture(Future<void> Function() body) => http.runWithClient(
    body,
    () => MockClient(
      (_) async =>
          http.Response(jsonEncode({'success': true, 'data': []}), 200),
    ),
  );

  testWidgets('Bottom tab hit targets stay in place during selection', (
    tester,
  ) async {
    await fixture(() async {
      await tester.pumpWidget(const MaterialApp(home: MainNavigation()));
      await tester.pump(const Duration(seconds: 1));
      final labels = [
        'Beranda',
        'Riwayat',
        'Monitoring',
        'Konsultasi',
        'Profil',
      ];
      final before = labels
          .map((label) => tester.getRect(find.byTooltip(label)))
          .toList();
      await tester.tap(find.byTooltip('Riwayat'));
      await tester.pump();
      for (var i = 0; i < labels.length; i++) {
        expect(tester.getRect(find.byTooltip(labels[i])), before[i]);
      }
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('Banner page change does not rebuild the Home content', (
    tester,
  ) async {
    await fixture(() async {
      await tester.pumpWidget(const MaterialApp(home: CustomerHome()));
      await tester.pump(const Duration(seconds: 1));
      var homeBuilds = 0;
      final previous = debugOnRebuildDirtyWidget;
      debugOnRebuildDirtyWidget = (element, builtOnce) {
        previous?.call(element, builtOnce);
        if (element.widget is CustomerHome) homeBuilds++;
      };
      try {
        final banner = tester.widget<PageView>(find.byType(PageView));
        banner.onPageChanged!(1);
        await tester.pump();
        expect(homeBuilds, 0);
      } finally {
        debugOnRebuildDirtyWidget = previous;
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  testWidgets('Route entrance does not stack a second content fade', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        theme: AppTheme.lightTheme,
        home: const Scaffold(),
      ),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) =>
            const Scaffold(body: AnimatedFadeIn(child: Text('Isi halaman'))),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final fades = find.descendant(
      of: find.byType(AnimatedFadeIn),
      matching: find.byType(FadeTransition),
    );
    for (final fade in tester.widgetList<FadeTransition>(fades)) {
      expect(fade.opacity.value, 1);
    }
    await tester.pumpAndSettle();
    expect(find.text('Isi halaman'), findsOneWidget);
  });
}
