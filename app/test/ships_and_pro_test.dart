import 'dart:io';

import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loadbook/screens/home.dart';
import 'package:loadbook/services/licence.dart';
import 'package:loadbook/store.dart';
import 'package:loadbook/ui/components/components.dart';
import 'package:loadbook/ui/theme/lb_theme.dart';
import 'package:loadbook/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _FakePaths extends Fake with MockPlatformInterfaceMixin implements PathProviderPlatform {
  final String root;
  _FakePaths(this.root);
  @override
  Future<String?> getApplicationSupportPath() async => root;
}

final _sampleText = File('assets/sample/sample_ship.json').readAsStringSync();

void main() {
  test('the sample ship is complete: every tool is ready', () {
    final s = Ship.fromFileText(_sampleText);
    expect(s.name, ShipStore.sampleName);
    for (final t in [Tool.draftSurvey, Tool.trimming, Tool.arrival, Tool.stability]) {
      expect(s.missingFor(t), isEmpty, reason: '$t');
    }
    expect(s.holds.length, 5);
    expect(s.tanks.length, greaterThan(8));
    expect(lcbLcfConsistency(s.hydroTable!).mismatch.abs(), lessThan(0.3));
  });

  testWidgets('saved ships: sample added, one click switches ship, choice remembered, remove', (tester) async {
    late ShipStore store, again;
    late Directory dir;
    await tester.runAsync(() async {
      dir = await Directory.systemTemp.createTemp('loadbook_ships');
      PathProviderPlatform.instance = _FakePaths(dir.path);
      store = ShipStore();
      await store.load();
      await store.save(const Ship(name: 'MV ALPHA', lbp: 180));
      await store.addSample(text: _sampleText);
    });
    expect(store.ships.length, 2);
    expect(store.ship!.name, ShipStore.sampleName);
    expect(store.ownShips, 1);

    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: buildLbTheme(LbPalette.dusk), home: HomeScreen(store: store)));
    await tester.pump();
    expect(find.text('Saved ships'), findsOneWidget);
    expect(find.text('Example ship, demo figures'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('MV ALPHA'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();
    expect(store.ship!.name, 'MV ALPHA');

    await tester.runAsync(() async {
      again = ShipStore();
      await again.load();
    });
    expect(again.ship!.name, 'MV ALPHA', reason: 'the ship in use is remembered at the next start');

    await tester.runAsync(() => store.remove(store.ships.firstWhere((s) => s.name == 'MV ALPHA')));
    expect(store.ships.single.name, ShipStore.sampleName);
    expect(File('${dir.path}/ships/MV_ALPHA.json').existsSync(), isFalse);
  });

  testWidgets('with Pro: the name is TrimStab Pro and no tool shows a Pro tag', (tester) async {
    late ShipStore store;
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('loadbook_pro');
      PathProviderPlatform.instance = _FakePaths(dir.path);
      store = ShipStore();
      await store.load();
      await store.addSample(text: _sampleText);
    });
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    licence.debugSetPremium(false);
    await tester.pumpWidget(MaterialApp(theme: buildLbTheme(LbPalette.dusk), home: HomeScreen(store: store)));
    await tester.pump();
    expect(appName, 'TrimStab');
    expect(find.byType(ProTag), findsWidgets);
    licence.debugSetPremium(true);
    await tester.pump();
    expect(appName, 'TrimStab Pro');
    expect(find.byType(ProTag), findsNothing);
    licence.debugSetPremium(false);
  });
}
