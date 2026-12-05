import 'package:flutter_test/flutter_test.dart';
import 'package:loadbook/screens/unit_converter_screen.dart';
import 'package:loadbook/ui/theme/lb_theme.dart';
import 'package:loadbook/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fonts.dart';

void main() {
  setUpAll(loadTestFonts);
  for (final (name, p, desktop) in [('day_phone', LbPalette.day, false), ('dusk_desktop', LbPalette.dusk, true), ('night_phone', LbPalette.night, false)]) {
    testWidgets('unit converter $name', (tester) async {
      tester.view.physicalSize = desktop ? const Size(1366, 768) : const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(debugShowCheckedModeBanner: false, theme: buildLbTheme(p, desktop: desktop), home: const UnitConverterScreen()));
      final s = tester.state<UnitConverterScreenState>(find.byType(UnitConverterScreen));
      s.setGroupForTest(3); // stowage factor
      s.value.text = '1.25';
      await tester.pumpAndSettle();
      expect(s.resultFor(1), closeTo(44.8516, 1e-4)); // 1.25 m3/mt in ft3/LT
      await expectLater(find.byType(UnitConverterScreen), matchesGoldenFile('goldens/units_$name.png'));
      expect(tester.takeException(), isNull);
    });
  }
}
