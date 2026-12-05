// Home screen pictures: 3 looks x phone/desktop, with and without a ship,
// plus 140 % text. Update with: flutter test --update-goldens
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loadbook/screens/shell.dart';
import 'package:loadbook/store.dart';
import 'package:loadbook/ui/theme/lb_theme.dart';
import 'package:loadbook/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fonts.dart';

ShipStore _store({required bool withShip}) {
  final s = ShipStore();
  if (withShip) {
    s.ships.add(const Ship(
      name: 'MV Example Star',
      imo: '9123456',
      lbp: 185,
      lightship: 9042,
      marks: DraftMarks(fwdAbaftFP: 5.27, midAbaftMidships: 0, aftForwardOfAP: 8.6),
      hydro: [
        HydroRow(draft: 5, displacement: 23000, tpc: 45, mctc: 500, lcb: -2, lcf: 1, km: 12),
        HydroRow(draft: 6, displacement: 27600, tpc: 46, mctc: 520, lcb: -1.8, lcf: 0.8, km: 11.5),
      ],
    ));
    s.current = 0;
    s.activity['MV Example Star'] = {
      'run_draftSurvey': DateTime(2026, 11, 28, 14, 20).toIso8601String(),
      'condition': 'Displacement 28,546.8 mt, quarter mean 5.95956 m',
    };
  }
  return s;
}

void main() {
  setUpAll(loadTestFonts);

  final cases = <(LbPalette, bool, bool, double)>[
    for (final p in LbPalette.values)
      for (final desktop in [false, true]) (p, desktop, true, 1.0),
    (LbPalette.day, false, false, 1.0),
    (LbPalette.dusk, true, false, 1.0),
    (LbPalette.day, false, true, 1.4),
    (LbPalette.dusk, true, true, 1.4),
  ];
  for (final (p, desktop, ship, scale) in cases) {
    final name = 'home_${ship ? 'ship' : 'noship'}_${p.name}_${desktop ? 'desktop' : 'phone'}${scale != 1 ? '_140' : ''}';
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
        home: AppShell(store: _store(withShip: ship)),
      ));
      await tester.pumpAndSettle();
      await expectLater(find.byType(AppShell), matchesGoldenFile('goldens/$name.png'));
      expect(tester.takeException(), isNull);
    });
  }
}
