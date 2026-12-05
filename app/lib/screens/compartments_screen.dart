import 'package:core/core.dart';
import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../ui/components/components.dart';
import '../ui/theme/lb_theme.dart';
import '../ui/theme/tokens.dart';
import '../widgets.dart';
import 'ship_hub.dart';

/// Steps 3 and 4: cargo holds or tanks. Any number; add, edit, delete, reorder.
class CompartmentsScreen extends StatefulWidget {
  final ShipStore store;
  final bool holds;
  const CompartmentsScreen({
    super.key,
    required this.store,
    required this.holds,
  });
  @override
  State<CompartmentsScreen> createState() => _CompartmentsScreenState();
}

const _tankKinds = {
  CompartmentKind.ballast: 'Ballast',
  CompartmentKind.fuelOil: 'Fuel oil',
  CompartmentKind.dieselOil: 'Diesel oil',
  CompartmentKind.freshWater: 'Fresh water',
  CompartmentKind.other: 'Other',
};

class _CompartmentsScreenState extends State<CompartmentsScreen> {
  late List<Compartment> items = widget.store.ship!.compartments
      .where(
        (c) => widget.holds
            ? c.kind == CompartmentKind.hold
            : c.kind != CompartmentKind.hold,
      )
      .toList();

  bool get _plusFwd => widget.store.ship!.bookletPositiveForward;
  String get _what => widget.holds ? 'hold' : 'tank';

  Future<void> _persist() async {
    final s = widget.store.ship!;
    final others = s.compartments
        .where(
          (c) => widget.holds
              ? c.kind != CompartmentKind.hold
              : c.kind == CompartmentKind.hold,
        )
        .toList();
    final all = widget.holds ? [...items, ...others] : [...others, ...items];
    await saveShip(widget.store, s.copyWith(compartments: all));
  }

  Future<void> _edit([int? index]) async {
    final old = index == null ? null : items[index];
    final sign = _plusFwd
        ? -1.0
        : 1.0; // shown to the user in the booklet's own sign
    final name = TextEditingController(
      text: old?.name ?? (widget.holds ? 'No.${items.length + 1} C. Hold' : ''),
    );
    String f(double? v) => v == null ? '' : v.toString();
    final cap = TextEditingController(text: f(old?.capacity));
    final lcg = TextEditingController(
      text: old == null ? '' : f(old.lcg * sign),
    );
    final vcg = TextEditingController(text: f(old?.vcg));
    final fsm = TextEditingController(text: old == null ? '' : f(old.maxFsm));
    var kind =
        old?.kind ??
        (widget.holds ? CompartmentKind.hold : CompartmentKind.ballast);
    final form = GlobalKey<FormState>();

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text(old == null ? 'Add a $_what' : 'Edit $_what'),
          content: SizedBox(
            width: 420,
            child: Form(
              key: form,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: name,
                      decoration: const InputDecoration(labelText: 'Name'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Please enter a name'
                          : null,
                    ),
                    if (!widget.holds)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: DropdownButtonFormField<CompartmentKind>(
                          initialValue: kind,
                          decoration: const InputDecoration(labelText: 'Type'),
                          items: [
                            for (final e in _tankKinds.entries)
                              DropdownMenuItem(
                                value: e.key,
                                child: Text(e.value),
                              ),
                          ],
                          onChanged: (v) => setLocal(() => kind = v ?? kind),
                        ),
                      ),
                    NumField('Capacity', 'm3', cap),
                    NumField(
                      'LCG from midships',
                      'm',
                      lcg,
                      allowNegative: true,
                      hint: _plusFwd
                          ? 'Plus = forward (as in your booklet)'
                          : 'Plus = aft, minus = forward',
                    ),
                    NumField('VCG above keel', 'm', vcg),
                    if (!widget.holds)
                      NumField(
                        'Max free surface moment',
                        't-m',
                        fsm,
                        hint: '0 if always pressed full or empty',
                      ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) Navigator.pop(context, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final c = Compartment(
      id:
          old?.id ??
          '${widget.holds ? 'h' : 't'}${DateTime.now().microsecondsSinceEpoch}',
      name: name.text.trim(),
      kind: kind,
      capacity: numOf(cap),
      lcg: numOf(lcg) * sign,
      vcg: numOf(vcg),
      maxFsm: widget.holds ? 0 : numOf(fsm),
      grainVhm: old?.grainVhm,
    );
    setState(() => index == null ? items.add(c) : items[index] = c);
    await _persist();
    if (mounted) toast(context, '${c.name} saved.');
  }

  /// Deletes at once; the message that follows can bring it back.
  Future<void> _delete(int i) async {
    final c = items[i];
    setState(() => items.removeAt(i));
    await _persist();
    if (!mounted) return;
    undoToast(context, '${c.name} deleted.', () async {
      setState(() => items.insert(i.clamp(0, items.length), c));
      await _persist();
    });
  }

  @override
  Widget build(BuildContext context) {
    final sign = _plusFwd ? -1.0 : 1.0;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.holds ? 'Step 3: Cargo holds' : 'Step 4: Tanks'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: Text('Add $_what'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Lb.s2, Lb.s2, Lb.s2, 0),
              child: GuideCard(
                pageKey: widget.holds ? 'holds' : 'tanks',
                prefs: widget.store.prefs,
                setPref: widget.store.setPref,
                steps: [
                  ['Press ', Icons.add, 'Add ${widget.holds ? 'hold' : 'tank'} for each one. Take the capacity, LCG and VCG from the capacity plan in the booklet${widget.holds ? '.' : '; a tank also needs its largest free surface moment.'}'],
                  const ['Tap a line to change it. ', Icons.delete_outline, 'deletes it, and Undo brings it back. Press and hold a line, then drag, to change the order.'],
                  const ['Nothing to save here: each change is kept at once.'],
                ],
              ),
            ),
            Expanded(child: items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(Lb.s3),
                    child: Text(
                      widget.holds
                          ? 'No holds yet. Add as many as your ship has: 5, 7, 9 or more.'
                          : 'No tanks yet. Add ballast, fuel, diesel and fresh water tanks.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ReorderableListView.builder(
                  padding: const EdgeInsets.fromLTRB(Lb.s2, Lb.s2, Lb.s2, 104),
                  itemCount: items.length,
                  onReorderItem: (a, b) async {
                    setState(() => items.insert(b, items.removeAt(a)));
                    await _persist();
                  },
                  itemBuilder: (context, i) {
                    final c = items[i];
                    final kind = widget.holds ? '' : '${_tankKinds[c.kind]}  ';
                    return Padding(
                      key: ValueKey(c.id),
                      padding: const EdgeInsets.only(bottom: Lb.s1),
                      child: Card(
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          leading: Icon(
                            widget.holds
                                ? Icons.inventory_2_outlined
                                : Icons.water_drop_outlined,
                            color: context.lb.c.accent,
                            size: 28,
                          ),
                          title: Text(c.name),
                          subtitle: Text(
                            '$kind${c.capacity.toStringAsFixed(0)} m3    '
                            'LCG ${(c.lcg * sign).toStringAsFixed(2)} m   VCG ${c.vcg.toStringAsFixed(2)} m',
                          ),
                          onTap: () => _edit(i),
                          trailing: IconButton(
                            tooltip: 'Delete (Undo brings it back)',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _delete(i),
                          ),
                        ),
                      ),
                    );
                  },
                )),
          ]),
        ),
      ),
    );
  }
}
