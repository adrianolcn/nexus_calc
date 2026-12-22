import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexus_calc/main.dart';
import 'package:nexus_calc/widgets/button_grid.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final size in const [Size(360, 640), Size(390, 844), Size(430, 932)]) {
    final name = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets('header and keypad fit a $name phone', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const NexusApp());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final grid = tester.getRect(find.byType(ButtonGrid));
      expect(
        tester.getRect(find.text('=')).bottom,
        lessThanOrEqualTo(grid.bottom),
      );
    });
  }
}
