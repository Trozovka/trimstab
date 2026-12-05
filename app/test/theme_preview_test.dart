// Renders a sample screen in Day, Dusk and Night (phone and desktop) to PNG
// files in test/goldens/. Update with: flutter test --update-goldens

import 'package:flutter_test/flutter_test.dart';
import 'package:loadbook/ui/theme/lb_theme.dart';
import 'package:loadbook/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fonts.dart';

void main() {
  setUpAll(loadTestFonts);

  for (final desktop in [false, true]) {
    for (final p in LbPalette.values) {
      final size = desktop ? const Size(1280, 800) : const Size(412, 915);
      testWidgets('preview ${p.name} ${desktop ? 'desktop' : 'phone'}', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildLbTheme(p, desktop: desktop),
          home: const _Preview(),
        ));
        await tester.pumpAndSettle();
        await expectLater(find.byType(_Preview),
            matchesGoldenFile('goldens/preview_${p.name}_${desktop ? 'desktop' : 'phone'}.png'));
      });
    }
  }
}

/// Sample screen only for the preview: not a real TrimStab screen.
class _Preview extends StatelessWidget {
  const _Preview();
  @override
  Widget build(BuildContext context) {
    final lb = context.lb;
    final c = lb.c;
    final tt = Theme.of(context).textTheme;
    Widget card(List<Widget> children) => Card(
          child: Padding(
            padding: const EdgeInsets.all(Lb.cardPad),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
          ),
        );
    Widget status(IconData i, String word, String text, Color col) => Row(children: [
          Icon(i, color: col, size: 22),
          const SizedBox(width: Lb.s1),
          Text(word, style: tt.titleSmall?.copyWith(color: col)),
          const SizedBox(width: Lb.s1),
          Expanded(child: Text(text, style: tt.bodySmall)),
        ]);
    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Expanded(child: Text(k, style: tt.bodyMedium?.copyWith(color: c.textSecondary))),
            Text(v, style: lbNum(tt.bodyMedium)),
          ]),
        );
    final field = TextField(
      controller: TextEditingController(text: '4.75'),
      textAlign: TextAlign.right,
      style: tt.headlineMedium,
      decoration: const InputDecoration(labelText: 'Forward, port', suffixText: 'm'),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Draft survey'), actions: [
        IconButton(onPressed: () {}, icon: Icon(Icons.contrast, color: c.onBar), tooltip: 'Look'),
      ]),
      body: ListView(padding: const EdgeInsets.all(Lb.s2), children: [
        card([
          Text('Forward marks', style: tt.titleLarge),
          const SizedBox(height: Lb.s2),
          field,
          const SizedBox(height: Lb.s2),
          status(Icons.warning_amber_rounded, 'Check', 'Port and starboard differ by 0.12 m', c.warning),
          const SizedBox(height: Lb.s1),
          status(Icons.check_circle_outline, 'OK', 'Within the ship\'s draft range', c.success),
        ]),
        const SizedBox(height: Lb.s2),
        card([
          Text('Displacement', style: tt.bodySmall),
          Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Text('28,546.8', style: tt.displaySmall),
            const SizedBox(width: Lb.s1),
            Text('mt', style: tt.titleLarge?.copyWith(color: c.textSecondary)),
          ]),
          const Divider(height: Lb.s3),
          row('Quarter mean draft', '5.95956 m'),
          row('1st trim correction', '+267.27 mt'),
          row('Density correction', '-696.28 mt'),
        ]),
        const SizedBox(height: Lb.s2),
        Row(children: [
          Expanded(child: FilledButton(onPressed: () {}, child: const Text('Calculate'))),
          const SizedBox(width: Lb.s2),
          Expanded(child: OutlinedButton(onPressed: () {}, child: const Text('Read back'))),
        ]),
        const SizedBox(height: Lb.s2),
        Row(children: [
          const FilledButton(onPressed: null, child: Text('Export PDF')),
          const SizedBox(width: Lb.s2),
          Expanded(child: Text('Needs Pro', style: tt.bodySmall?.copyWith(color: c.disabled))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(border: Border.all(color: c.brass), borderRadius: BorderRadius.circular(Lb.radiusChip)),
            child: Text('Pro', style: tt.labelMedium?.copyWith(color: c.brass)),
          ),
        ]),
        const SizedBox(height: Lb.s3),
        Text('A cross-check. The class-approved loading computer remains the official tool.', style: tt.bodySmall),
      ]),
    );
  }
}

