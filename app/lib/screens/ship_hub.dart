import 'package:core/core.dart';
import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../ui/components/components.dart';
import '../ui/layout.dart';
import '../ui/theme/lb_theme.dart';
import '../ui/theme/tokens.dart';
import '../ui/theme_menu.dart';
import '../widgets.dart';
import 'compartments_screen.dart';
import 'hydro_screen.dart';
import 'ship_particulars.dart';

/// The ship page: four steps as cards, each saying how far it is filled.
class ShipHubScreen extends StatelessWidget {
  final ShipStore store;
  const ShipHubScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final s = store.ship;
      if (s == null) return ShipParticularsScreen(store: store);
      final steps = [
        (
          1,
          'Main details',
          Icons.description_outlined,
          s.lbp == null
              ? 'Not filled'
              : 'LBP ${s.lbp} m, lightship ${s.lightship} mt',
          s.lbp != null && s.marks != null,
          () => ShipParticularsScreen(store: store, ship: s),
        ),
        (
          2,
          'Hydrostatic table',
          Icons.table_chart_outlined,
          s.hydro.isEmpty
              ? 'Not filled'
              : '${s.hydro.length} rows, ${s.hydro.first.draft.toStringAsFixed(2)} to ${s.hydro.last.draft.toStringAsFixed(2)} m',
          s.hydro.length >= 2,
          () => HydroScreen(store: store),
        ),
        (
          3,
          'Cargo holds',
          Icons.inventory_2_outlined,
          s.holds.isEmpty ? 'None yet' : '${s.holds.length} holds',
          s.holds.isNotEmpty,
          () => CompartmentsScreen(store: store, holds: true),
        ),
        (
          4,
          'Tanks',
          Icons.water_drop_outlined,
          s.tanks.isEmpty ? 'None yet' : '${s.tanks.length} tanks',
          s.tanks.isNotEmpty,
          () => CompartmentsScreen(store: store, holds: false),
        ),
      ];
      final cols = switch (context.form) {
        LbForm.phone => 1,
        LbForm.tablet => 2,
        LbForm.desktop => 2,
      };
      return Scaffold(
        appBar: AppBar(
          title: Text(s.name),
          actions: [
            ThemeMenuButton(store: store),
            const SizedBox(width: Lb.s1),
          ],
        ),
        body: LbPage(
          maxWidth: 1000,
          children: [
            TileGrid(
              columns: cols,
              children: [
                for (final (n, title, icon, status, done, page) in steps)
                  _StepCard(
                    n: n,
                    title: title,
                    icon: icon,
                    status: status,
                    done: done,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => page()),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Lb.s3),
            Text(
              'Fill the steps in any order. Each tool tells you if it needs something more.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      );
    },
  );
}

class _StepCard extends StatelessWidget {
  final int n;
  final String title, status;
  final IconData icon;
  final bool done;
  final VoidCallback onTap;
  const _StepCard({
    required this.n,
    required this.title,
    required this.icon,
    required this.status,
    required this.done,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final lb = context.lb;
    final tt = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Lb.cardPad),
          child: Row(
            children: [
              Icon(icon, size: 32, color: lb.c.accent),
              const SizedBox(width: Lb.s2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Step $n: $title',
                      style: tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    StatusChip(
                      done ? LbStatus.ok(status) : LbStatus.note(status),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: lb.c.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared helper: save a changed copy of the current ship.
Future<void> saveShip(ShipStore store, Ship updated) =>
    store.save(updated, replacing: store.ship);
