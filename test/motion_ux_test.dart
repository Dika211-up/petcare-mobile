import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare_mobile_app/shared/app_motion.dart';
import 'package:petcare_mobile_app/shared/animated_fade_in.dart';

void main() {
  testWidgets(
    'Reduced motion reveals content immediately without delayed timers',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: AnimatedFadeIn(
              delay: Duration(seconds: 2),
              child: Text('Konten'),
            ),
          ),
        ),
      );
      expect(
        tester
            .widget<FadeTransition>(find.byType(FadeTransition).last)
            .opacity
            .value,
        1,
      );
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Short page transition preserves route arguments, form and back navigation',
    (tester) async {
      final field = TextEditingController();
      addTearDown(field.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            pageTransitionsTheme: const PageTransitionsTheme(
              builders: {TargetPlatform.android: AppPageTransitionsBuilder()},
            ),
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: Column(
                children: [
                  TextField(controller: field),
                  TextButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        settings: const RouteSettings(arguments: 'booking'),
                        builder: (context) => Scaffold(
                          appBar: AppBar(),
                          body: Text(
                            ModalRoute.of(context)!.settings.arguments
                                as String,
                          ),
                        ),
                      ),
                    ),
                    child: const Text('Lanjut'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'Milo');
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      expect(find.text('booking'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Milo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
