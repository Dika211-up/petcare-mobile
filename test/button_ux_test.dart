import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:petcare_mobile_app/shared/custom_button.dart';

void main() {
  testWidgets(
    'Loading keeps button bounds, disables repeat taps, reduced motion skips press scale',
    (tester) async {
      var loading = false;
      var submits = 0;
      late StateSetter update;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: Center(
                child: UnconstrainedBox(
                  child: StatefulBuilder(
                    builder: (context, setState) {
                      update = setState;
                      return CustomButton(
                        isLoading: loading,
                        onPressed: () {
                          submits++;
                          update(() => loading = true);
                        },
                        child: const Text('Konfirmasi pilihan layanan'),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final before = tester.getSize(find.byType(CustomButton));
      await tester.tap(find.byType(CustomButton));
      await tester.pump();
      expect(tester.getSize(find.byType(CustomButton)), before);
      expect(
        tester
            .widget<ScaleTransition>(
              find
                  .descendant(
                    of: find.byType(CustomButton),
                    matching: find.byType(ScaleTransition),
                  )
                  .first,
            )
            .scale
            .value,
        1,
      );
      await tester.tap(find.byType(CustomButton));
      expect(submits, 1);
      update(() => loading = false);
      await tester.pump();
      expect(tester.getSize(find.byType(CustomButton)), before);
      await tester.tap(find.byType(CustomButton));
      expect(submits, 2);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
