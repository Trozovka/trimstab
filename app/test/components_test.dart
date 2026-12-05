// Component gallery screenshots (test/goldens/components_*.png) and a few
// behaviour checks. Update pictures with: flutter test --update-goldens
import 'package:flutter_test/flutter_test.dart';
import 'package:loadbook/ui/components/components.dart';
import 'package:loadbook/ui/theme/lb_theme.dart';
import 'package:loadbook/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fonts.dart';

void main() {
  setUpAll(loadTestFonts);

  test('feet and inches convert to metres; swell readings average', () {
    final m = DraftMarkInput(unit: DraftUnit.feetInches);
    m.readings.first.feet.text = '15';
    m.readings.first.inches.text = '6';
    expect(m.metres, closeTo(4.7244, 1e-9)); // 186 in x 0.0254
    final s = DraftMarkInput();
    s.readings.first.metres.text = '4.70';
    s.addReading();
    s.readings[1].metres.text = '4,80'; // comma accepted
    expect(s.metres, closeTo(4.75, 1e-12));
    s.readings[1].metres.text = 'x';
    expect(s.metres, isNull); // a bad reading is never ignored silently
  });

  test('thousands separator', () {
    expect(lbThousands(28546.83, 1), '28,546.8');
    expect(lbThousands(-696.28, 2), '-696.28');
  });

  final cases = [
    for (final p in LbPalette.values) (p, false, 1.0),
    (LbPalette.dusk, true, 1.0),
    (LbPalette.day, false, 1.4),
  ];
  for (final (p, desktop, scale) in cases) {
    final name = 'components_${p.name}_${desktop ? 'desktop' : 'phone'}${scale != 1 ? '_140' : ''}';
    testWidgets(name, (tester) async {
      tester.view.physicalSize = desktop ? const Size(1280, 1100) : const Size(412, 1900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildLbTheme(p, desktop: desktop),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: _Gallery(desktop: desktop),
      ));
      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();
      await expectLater(find.byType(_Gallery), matchesGoldenFile('goldens/$name.png'));
      expect(tester.takeException(), isNull); // no overflow at any size
    });
  }
}

class _Gallery extends StatefulWidget {
  final bool desktop;
  const _Gallery({required this.desktop});
  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  final keypad = KeypadController();
  final fwdP = DraftMarkInput()..readings.first.metres.text = '4.75';
  final fwdS = DraftMarkInput()
    ..readings.first.metres.text = '4.88'
    ..addReading();
  final aft = DraftMarkInput(unit: DraftUnit.feetInches);
  final density = TextEditingController(text: '1.000');

  @override
  void initState() {
    super.initState();
    fwdS.readings[1].metres.text = '4.84';
    aft.readings.first.feet.text = '23';
    aft.readings.first.inches.text = '5';
  }

  @override
  Widget build(BuildContext context) {
    final entry = [
      SectionCard(title: 'Forward marks', children: [
        DraftInputField(label: 'Forward, port', input: fwdP, highlighted: true),
        const SizedBox(height: Lb.s3),
        DraftInputField(
          label: 'Forward, starboard',
          input: fwdS,
          status: const LbStatus.check('Port and starboard differ by 0.11 m. Check list or reading.'),
        ),
      ]),
      const SizedBox(height: Lb.s2),
      SectionCard(title: 'Aft marks', children: [DraftInputField(label: 'Aft, port', input: aft)]),
      const SizedBox(height: Lb.s2),
      SectionCard(title: 'Dock water', children: [
        NumberField(label: 'Density', unit: 't/m3', controller: density, status: const LbStatus.ok('Within 0.990 to 1.035')),
      ]),
    ];
    final result = [
      const SectionCard(children: [
        ResultHero(
          label: 'Displacement',
          value: '28,546.8',
          unit: 'mt',
          caption: 'Corrected for trim, hog/sag and density',
          status: LbStatus.ok('Inside the hydrostatic table'),
        ),
      ]),
      const SizedBox(height: Lb.s2),
      const SectionCard(children: [
        BreakdownTable(rows: [
          BreakdownRow.heading('Drafts'),
          BreakdownRow('Forward draft at FP', '4.68140', 'm'),
          BreakdownRow('Aft draft at AP', '7.26511', 'm'),
          BreakdownRow('True trim (+ by stern)', '2.58371', 'm'),
          BreakdownRow('Quarter mean draft', '5.95956', 'm', strong: true),
          BreakdownRow.heading('Displacement'),
          BreakdownRow('From table', '28,976.0', 'mt'),
          BreakdownRow('1st trim correction', '+267.27', 'mt'),
          BreakdownRow('2nd trim correction', '+0.81', 'mt'),
          BreakdownRow('Density correction', '-696.28', 'mt'),
          BreakdownRow('Displacement', '28,546.8', 'mt', strong: true),
        ]),
      ]),
      const SizedBox(height: Lb.s2),
      const StatusChip(LbStatus.error('Draft 15.20 m is above the summer load line draft.')),
      const SizedBox(height: Lb.s1),
      const StatusChip(LbStatus.note('Cross-check only. The class-approved loading computer remains the official tool.')),
    ];
    final tiles = TileGrid(
      columns: widget.desktop ? 3 : 2,
      children: const [
        ToolTile(icon: Icons.straighten, title: 'Draft survey', status: 'Last run: 28 Nov, 14:20'),
        ToolTile(icon: Icons.balance, title: 'Trimming', status: 'Not run yet', pro: true),
        ToolTile(icon: Icons.waves, title: 'Stability (GM)', status: 'Needs tanks', enabled: false),
      ],
    );
    final body = widget.desktop
        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(children: entry)),
            const SizedBox(width: Lb.s3),
            Expanded(child: Column(children: [...result, const SizedBox(height: Lb.s2), tiles])),
          ])
        : Column(children: [...entry, const SizedBox(height: Lb.s2), ...result, const SizedBox(height: Lb.s2), tiles]);
    return KeypadScope(
      controller: keypad,
      child: Scaffold(
        appBar: AppBar(title: const Text('Components')),
        body: SingleChildScrollView(padding: const EdgeInsets.all(Lb.s2), child: body),
        bottomNavigationBar: widget.desktop ? null : NumericKeypad(controller: keypad, onNext: () {}),
      ),
    );
  }
}
