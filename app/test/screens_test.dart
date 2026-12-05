// Pictures of the ship data and settings screens. Update with:
// flutter test --update-goldens test/screens_test.dart
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loadbook/screens/compartments_screen.dart';
import 'package:loadbook/screens/help_screen.dart';
import 'package:loadbook/screens/hydro_screen.dart';
import 'package:loadbook/screens/settings_screen.dart';
import 'package:loadbook/screens/ship_hub.dart';
import 'package:loadbook/screens/ship_particulars.dart';
import 'package:loadbook/store.dart';
import 'package:loadbook/ui/theme/lb_theme.dart';
import 'package:loadbook/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fonts.dart';

ShipStore _store() {
  final s = ShipStore();
  s.ships.add(Ship(
    name: 'MV Example Star',
    imo: '9123456',
    lbp: 185,
    lightship: 9042,
    marks: const DraftMarks(fwdAbaftFP: 5.27, midAbaftMidships: 0, aftForwardOfAP: 8.6),
    hydro: [
      for (var i = 0; i < 12; i++)
        HydroRow(draft: 5 + i * 0.1, displacement: 23000 + i * 460, tpc: 45 + i * 0.05, mctc: 500 + i * 2, lcb: -2 + i * 0.02, lcf: 1 - i * 0.03, km: 12 - i * 0.05),
    ],
    compartments: [
      for (var i = 1; i <= 7; i++)
        Compartment(id: 'h$i', name: 'No.$i C. Hold', kind: CompartmentKind.hold, capacity: 9000.0 + i * 120, lcg: 70 - i * 20.0, vcg: 9.5, maxFsm: 0),
    ],
  ));
  s.current = 0;
  return s;
}

void main() {
  setUpAll(loadTestFonts);

  final screens = <String, Widget Function(ShipStore)>{
    'ship': (s) => ShipHubScreen(store: s),
    'particulars': (s) => ShipParticularsScreen(store: s, ship: s.ship),
    'hydro': (s) => HydroScreen(store: s),
    'holds': (s) => CompartmentsScreen(store: s, holds: true),
    'settings': (s) => SettingsScreen(store: s),
    'help': (s) => HelpScreen(store: s),
  };
  final looks = <(LbPalette, bool, double)>[
    (LbPalette.day, false, 1.0),
    (LbPalette.night, false, 1.0),
    (LbPalette.dusk, true, 1.0),
    (LbPalette.day, false, 1.4),
  ];
  for (final e in screens.entries) {
    for (final (p, desktop, scale) in looks) {
      final name = 'screen_${e.key}_${p.name}_${desktop ? 'desktop' : 'phone'}${scale != 1 ? '_140' : ''}';
      testWidgets(name, (tester) async {
        tester.view.physicalSize = desktop ? const Size(1366, 768) : const Size(412, 915);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildLbTheme(p, desktop: desktop),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: e.value(_store()),
        ));
        await tester.pumpAndSettle();
        if (e.key == 'help') {
          await tester.tap(find.text('Draft survey').last); // open the formulas
          await tester.pumpAndSettle();
          await tester.drag(find.byType(ListView).first, const Offset(0, -900));
          await tester.pumpAndSettle();
        }
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
