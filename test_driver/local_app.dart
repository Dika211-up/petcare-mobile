import 'package:flutter/widgets.dart';
import 'package:flutter_driver/driver_extension.dart';
import 'package:flutter_driver/flutter_driver.dart' show SerializableFinder;
import 'package:flutter_test/flutter_test.dart' as test;
import 'package:petcare_mobile_app/main.dart' as app;

// Test-only entrypoint; the production entrypoint does not enable remote control.
void main() {
  enableFlutterDriverExtension(finders: [IconFinderExtension()]);
  app.main();
}

// Navigation icons have no labels/keys; locate the actual icon without changing UI.
class IconFinder extends SerializableFinder {
  IconFinder(this.codePoint);
  final int codePoint;
  @override
  String get finderType => 'ByIconCodePoint';
  @override
  Map<String, String> serialize() => {
    ...super.serialize(),
    'codePoint': '$codePoint',
  };
}

class IconFinderExtension extends FinderExtension {
  @override
  String get finderType => 'ByIconCodePoint';
  @override
  SerializableFinder deserialize(
    Map<String, String> params,
    DeserializeFinderFactory finderFactory,
  ) => IconFinder(int.parse(params['codePoint']!));
  @override
  test.Finder createFinder(
    SerializableFinder finder,
    CreateFinderFactory finderFactory,
  ) => test.find.byWidgetPredicate(
    (widget) => widget is Icon &&
        widget.icon?.codePoint == (finder as IconFinder).codePoint,
  );
}
