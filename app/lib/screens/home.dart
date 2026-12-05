import 'package:core/core.dart';
import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../ui/components/components.dart';
import '../ui/layout.dart';
import '../ui/theme/lb_theme.dart';
import '../ui/theme/tokens.dart';
import '../ui/theme_menu.dart';
import '../widgets.dart' show toast, undoToast;
import '../services/licence.dart';
import 'arrival_screen.dart';
import 'premium_sheet.dart';
import 'draft_survey_screen.dart';
import 'ship_particulars.dart';
import 'stability_screen.dart';
import 'trimming_screen.dart';
import 'unit_converter_screen.dart';

class _ToolDef {
  final String title;
  final IconData icon;
  final Tool? tool; // ship data needed by this tool
  final bool built;
  final bool pro;
  final bool needsShip;
  const _ToolDef(
    this.title,
    this.icon,
    this.tool, {
    this.built = true,
    this.pro = false,
    this.needsShip = true,
  });
}

const _tools = [
  _ToolDef('Draft survey', Icons.straighten, Tool.draftSurvey),
  _ToolDef('Trimming', Icons.balance, Tool.trimming, pro: true),
  _ToolDef(
    'Arrival drafts',
    Icons.flag_outlined,
    Tool.arrival,
    pro: true,
  ),
  _ToolDef('Stability (GM)', Icons.waves, Tool.stability),
  _ToolDef(
    'Grain Forms (NCB, AMSA, etc.)',
    Icons.grass,
    Tool.grain,
    built: false,
    pro: true,
  ),
  _ToolDef(
    'Unit converter',
    Icons.swap_horiz,
    null,
    needsShip: false,
  ),
];

class HomeScreen extends StatelessWidget {
  final ShipStore store;
  final VoidCallback? openShip; // switch to the Ship tab
  const HomeScreen({super.key, required this.store, this.openShip});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, licence]),
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        // The sidebar already says TrimStab on tablets and Windows.
        title: Text(context.form == LbForm.phone ? appName : 'Tools'),
        actions: [
          ThemeMenuButton(store: store),
          const SizedBox(width: Lb.s1),
        ],
      ),
      body: store.ship == null
          ? _NoShip(store: store)
          : _WithShip(store: store, openShip: openShip),
    ),
  );
}

// ---------------------------------------------------------------- no ship yet

class _NoShip extends StatelessWidget {
  final ShipStore store;
  const _NoShip({required this.store});

  @override
  Widget build(BuildContext context) {
    final lb = context.lb;
    final tt = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Lb.s3),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionCard(
                padding: const EdgeInsets.all(Lb.s4),
                children: [
                  Icon(
                    Icons.directions_boat_outlined,
                    size: 56,
                    color: lb.c.accent,
                  ),
                  const SizedBox(height: Lb.s2),
                  Text(
                    'No ship yet',
                    style: tt.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: Lb.s3),
                  FilledButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ShipParticularsScreen(store: store),
                      ),
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Add your ship'),
                  ),
                  const SizedBox(height: Lb.s2),
                  OutlinedButton.icon(
                    onPressed: () => store.addSample(),
                    icon: const Icon(Icons.directions_boat_outlined),
                    label: const Text('Open the sample ship'),
                  ),
                  const SizedBox(height: Lb.s1),
                  Text(
                    'A filled example ship, to try every tool before you enter your own.',
                    style: tt.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
              const SizedBox(height: Lb.s4),
              const SizedBox.shrink(),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ ship is added

class _WithShip extends StatelessWidget {
  final ShipStore store;
  final VoidCallback? openShip;
  const _WithShip({required this.store, this.openShip});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final form = lbFormOf(box.maxWidth);
      final tt = Theme.of(context).textTheme;
      final header = _ShipHeader(store: store, openShip: openShip);
      final disclaimer = const SizedBox.shrink();

      if (box.maxWidth >= 900) {
        // Windows / wide: two panes using the full width.
        final cols = box.maxWidth >= 1500 ? 4 : 3;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 380,
              child: ListView(
                padding: const EdgeInsets.all(Lb.s3),
                children: [
                  header,
                  const SizedBox(height: Lb.s2),
                  ShipsCard(store: store),
                  const SizedBox(height: Lb.s2),
                  _ShipSteps(store: store, openShip: openShip),
                  const SizedBox(height: Lb.s3),
                  disclaimer,
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(0, Lb.s3, Lb.s3, Lb.s3),
                children: [
                  Text('Tools', style: tt.titleLarge),
                  const SizedBox(height: Lb.s2),
                  _tiles(context, cols),
                ],
              ),
            ),
          ],
        );
      }
      final cols = form == LbForm.phone ? 2 : 3;
      return ListView(
        padding: const EdgeInsets.all(Lb.s2),
        children: [
          header,
          const SizedBox(height: Lb.s3),
          Text('Tools', style: tt.titleLarge),
          const SizedBox(height: Lb.s2),
          _tiles(context, cols),
          const SizedBox(height: Lb.s3),
          ShipsCard(store: store),
          const SizedBox(height: Lb.s3),
          disclaimer,
          const SizedBox(height: Lb.s2),
        ],
      );
    },
  );

  Widget _tiles(BuildContext context, int cols) {
    final ship = store.ship!;
    return TileGrid(
      columns: cols,
      children: [
        for (final t in _tools)
          Builder(
            builder: (context) {
              final missing = t.tool == null
                  ? const <String>[]
                  : ship.missingFor(t.tool!);
              final last = t.tool == null ? null : store.lastRun(t.tool!);
              final String status;
              if (!t.built) {
                status = 'Coming in the next version';
              } else if (!t.needsShip) {
                status = 'Weight, volume, stowage factor, density';
              } else if (missing.isNotEmpty) {
                status = missing.length == 1
                    ? 'Needs: ${missing.first}'
                    : 'Needs ${missing.length} ship details';
              } else {
                status = last == null
                    ? 'Not run yet'
                    : 'Last run: ${lbWhen(last)}';
              }
              return ToolTile(
                icon: t.icon,
                title: t.title,
                status: status,
                pro: t.pro && !licence.premium,
                enabled: t.built && missing.isEmpty,
                onTap: () => _open(context, t, missing),
              );
            },
          ),
      ],
    );
  }

  void _open(BuildContext context, _ToolDef t, List<String> missing) {
    if (!t.built) {
      toast(context, '${t.title}: coming in the next version.');
      return;
    }
    if (t.pro && !licence.premium) {
      showPremium(context, feature: t.title);
      return;
    }
    if (t.title == 'Unit converter') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => UnitConverterScreen(store: store)));
      return;
    }
    if (missing.isNotEmpty) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('${t.title} needs a few ship details'),
          content: Text(missing.map((m) => '- $m').join('\n')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Later'),
            ),
            if (openShip != null)
              FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  openShip!();
                },
                child: const Text('Go to ship'),
              ),
          ],
        ),
      );
      return;
    }
    final Widget page = switch (t.tool) {
      Tool.draftSurvey => DraftSurveyScreen(ship: store.ship!, store: store),
      Tool.trimming => TrimmingScreen(ship: store.ship!, store: store),
      Tool.stability => StabilityScreen(ship: store.ship!, store: store),
      Tool.arrival => ArrivalScreen(ship: store.ship!, store: store),
      _ => throw StateError('${t.title} is marked built but has no screen'),
    };
    if (t.tool != Tool.draftSurvey) store.recordRun(t.tool!);
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }
}

class _ShipHeader extends StatelessWidget {
  final ShipStore store;
  final VoidCallback? openShip;
  const _ShipHeader({required this.store, this.openShip});

  @override
  Widget build(BuildContext context) {
    final lb = context.lb;
    final tt = Theme.of(context).textTheme;
    final s = store.ship!;
    final last = store.lastRun(Tool.draftSurvey);
    Widget line(String k, String v) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(k, style: tt.bodySmall)),
          Expanded(child: Text(v, style: lbNum(tt.bodyMedium))),
        ],
      ),
    );
    return SectionCard(
      children: [
        Row(
          children: [
            Icon(Icons.directions_boat, color: lb.c.accent, size: 32),
            const SizedBox(width: Lb.s2),
            Expanded(child: Text(s.name, style: tt.headlineSmall)),
          ],
        ),
        const SizedBox(height: Lb.s1),
        line('IMO', s.imo?.isNotEmpty == true ? s.imo! : 'Not entered'),
        line('Last survey', last == null ? 'None yet' : lbWhen(last)),
        line(
          'Condition',
          store.lastCondition ?? 'Not known until the first draft survey',
        ),
        if (openShip != null) ...[
          const SizedBox(height: Lb.s2),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: openShip,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Ship details'),
            ),
          ),
        ],
      ],
    );
  }
}

/// Saved ships: one click makes a ship the working ship.
class ShipsCard extends StatelessWidget {
  final ShipStore store;
  const ShipsCard({super.key, required this.store});

  void _add(BuildContext context) {
    if (store.ownShips >= 1 && !licence.premium) {
      showPremium(context, feature: 'More than one ship');
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => ShipParticularsScreen(store: store)));
  }

  Future<void> _remove(BuildContext context, Ship s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove ${s.name}?'),
        content: const Text('The ship file is deleted from this device. Saved survey records are kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Remove')),
        ],
      ),
    );
    if (ok != true) return;
    await store.remove(s);
    if (context.mounted) undoToast(context, '${s.name} removed.', () => store.save(s));
  }

  @override
  Widget build(BuildContext context) {
    final lb = context.lb;
    final tt = Theme.of(context).textTheme;
    return SectionCard(
      title: 'Saved ships',
      children: [
        for (final (i, s) in store.ships.indexed)
          Semantics(
            button: true,
            selected: i == store.current,
            label: '${s.name}${i == store.current ? ', in use' : ''}',
            child: InkWell(
              onTap: () => store.select(i),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(
                      i == store.current ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: i == store.current ? lb.c.accent : lb.c.textSecondary,
                    ),
                    const SizedBox(width: Lb.s1),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.name, style: tt.bodyLarge?.copyWith(fontWeight: i == store.current ? FontWeight.w600 : null)),
                          Text(
                            s.name == ShipStore.sampleName
                                ? 'Example ship, demo figures'
                                : '${s.hydro.length} table rows, ${s.holds.length} holds, ${s.tanks.length} tanks',
                            style: tt.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove ${s.name}',
                      onPressed: () => _remove(context, s),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: Lb.s1),
        Wrap(
          spacing: Lb.s1,
          runSpacing: Lb.s1,
          children: [
            OutlinedButton.icon(onPressed: () => _add(context), icon: const Icon(Icons.add), label: const Text('Add ship')),
            if (!store.hasSample)
              TextButton.icon(
                onPressed: () => store.addSample(),
                icon: const Icon(Icons.directions_boat_outlined),
                label: const Text('Sample ship'),
              ),
          ],
        ),
      ],
    );
  }
}

/// Wide screens only: how complete the ship data is.
class _ShipSteps extends StatelessWidget {
  final ShipStore store;
  final VoidCallback? openShip;
  const _ShipSteps({required this.store, this.openShip});

  @override
  Widget build(BuildContext context) {
    final s = store.ship!;
    final steps = [
      ('Main details', s.lbp != null && s.marks != null),
      ('Hydrostatic table', s.hydro.length >= 2),
      ('Cargo holds', s.holds.isNotEmpty),
      ('Tanks', s.tanks.isNotEmpty),
    ];
    return SectionCard(
      title: 'Ship data',
      children: [
        for (final (i, (name, done)) in steps.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: StatusChip(
              done
                  ? LbStatus.ok('Step ${i + 1}: $name')
                  : LbStatus.note('Step ${i + 1}: $name, not filled'),
            ),
          ),
      ],
    );
  }
}
