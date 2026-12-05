import 'package:core/core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../ui/components/components.dart';
import '../ui/theme/lb_theme.dart';
import '../widgets.dart';
import 'premium_sheet.dart';
import 'ship_hub.dart';
import '../services/licence.dart';

/// Step 2: hydrostatic table. Paste straight from Excel / LibreOffice
/// (copy the cells, then "Paste from Excel"), or add rows by hand.
class HydroScreen extends StatefulWidget {
  final ShipStore store;
  const HydroScreen({super.key, required this.store});
  @override
  State<HydroScreen> createState() => _HydroScreenState();
}

class _HydroScreenState extends State<HydroScreen> {
  late List<HydroRow> rows = List.of(widget.store.ship!.hydro);
  String? problem;

  /// Earlier states of the table, newest last. Undo takes the last one back.
  final List<List<HydroRow>> _history = [];
  bool _unsaved = false;

  /// Every change to the table goes through here so that it can be undone.
  void _change(void Function() f) {
    _history.add(List.of(rows));
    if (_history.length > 50) _history.removeAt(0);
    setState(() {
      f();
      _unsaved = true;
    });
  }

  void undo() {
    if (_history.isEmpty) return;
    setState(() {
      rows = _history.removeLast();
      problem = null;
      _unsaved = true;
    });
  }

  void _deleteRow(int i) {
    final gone = rows[i];
    _change(() => rows = List.of(rows)..removeAt(i));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        duration: const Duration(seconds: 8),
        content: Text('Row ${gone.draft.toStringAsFixed(2)} m deleted.'),
        action: SnackBarAction(label: 'Undo', onPressed: undo),
      ));
  }

  bool get _plusFwd => widget.store.ship!.bookletPositiveForward;

  /// Some booklets give LCB and LCF from the aft perpendicular.
  bool fromAP = false;

  /// LCB/LCF sign check (see core lcbLcfConsistency). Null when too few rows.
  LbStatus? get signCheck {
    if (rows.length < 5) return null;
    try {
      final c = lcbLcfConsistency(HydroTable(rows));
      if (c.mismatch > 0.5) {
        return LbStatus.check('LCB and LCF do not agree (off by ${c.mismatch.toStringAsFixed(1)} m near '
            '${c.atDraft.toStringAsFixed(2)} m). A minus sign may be missing, often hidden by the cell format '
            'in Excel. Compare those rows with the booklet.');
      }
      return const LbStatus.ok('LCB and LCF agree with each other (sign check passed).');
    } catch (_) {
      return null;
    }
  }

  /// Parse pasted cells: one row per line, columns in this order:
  /// draft, displacement, TPC, MCTC, LCB, LCF, KM. Header lines are skipped.
  (List<HydroRow>, int skipped) _parse(String text) {
    final out = <HydroRow>[];
    var skipped = 0;
    final sign = _plusFwd ? -1.0 : 1.0;
    for (final line in text.split(RegExp(r'\r?\n'))) {
      if (line.trim().isEmpty) continue;
      final cells = line
          .split(RegExp(r'\t|;|,(?=\s*-?\d)'))
          .map((c) => c.trim())
          .where((c) => c.isNotEmpty)
          .toList();
      final nums = cells
          .map((c) => double.tryParse(c.replaceAll(' ', '')))
          .toList();
      if (nums.length < 7 || nums.take(7).any((n) => n == null)) {
        skipped++;
        continue;
      }
      out.add(
        HydroRow(
          draft: nums[0]!,
          displacement: nums[1]!,
          tpc: nums[2]!,
          mctc: nums[3]!,
          // from AP: position aft of midships = LBP/2 - distance forward of AP
          lcb: fromAP ? widget.store.ship!.lbp! / 2 - nums[4]! : nums[4]! * sign,
          lcf: fromAP ? widget.store.ship!.lbp! / 2 - nums[5]! : nums[5]! * sign,
          km: nums[6]!,
        ),
      );
    }
    return (out, skipped);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    if (text.trim().isEmpty) {
      if (mounted) {
        toast(context, 'Nothing to paste. Copy the table cells first.');
      }
      return;
    }
    final (parsed, skipped) = _parse(text);
    if (parsed.isEmpty) {
      setState(
        () => problem = 'No rows found. Columns must be: draft, displacement, TPC, MCTC, LCB, LCF, KM.',
      );
      return;
    }
    final byDraft = {for (final r in rows) r.draft: r};
    for (final r in parsed) {
      byDraft[r.draft] = r; // pasted rows replace rows with the same draft
    }
    _change(() {
      rows = byDraft.values.toList()
        ..sort((a, b) => a.draft.compareTo(b.draft));
      problem = null;
    });
    if (mounted) {
      toast(
        context,
        'Added ${parsed.length} rows${skipped > 0 ? ', skipped $skipped header lines' : ''}.',
      );
    }
  }

  Future<void> _save() async {
    try {
      if (rows.length >= 2) {
        HydroTable(rows); // checks order, duplicates, rising displacement
      }
    } on ArgumentError catch (e) {
      setState(() => problem = '${e.message}');
      return;
    }
    await saveShip(widget.store, widget.store.ship!.copyWith(hydro: rows));
    _unsaved = false;
    if (!mounted) return;
    toast(context, 'Hydrostatic table saved (${rows.length} rows).');
    Navigator.pop(context);
  }

  /// Add a row, or change an existing one ([edit] = its index).
  Future<void> _addRow({int? edit}) async {
    final old = edit == null ? null : rows[edit];
    final c = [
      for (final v in old == null
          ? List<double?>.filled(7, null)
          : <double?>[old.draft, old.displacement, old.tpc, old.mctc, old.lcb, old.lcf, old.km])
        TextEditingController(text: v == null ? '' : v.toString()),
    ];
    const labels = [
      'Draft (m)',
      'Displacement (mt)',
      'TPC (t/cm)',
      'MCTC (t-m/cm)',
      'LCB (m)',
      'LCF (m)',
      'KM (m)',
    ];
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(old == null ? 'Add a row' : 'Change the row at ${old.draft.toStringAsFixed(2)} m'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (old != null)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text('LCB and LCF are shown as in the table: metres from midships, plus = aft.'),
                ),
              for (var i = 0; i < 7; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: TextField(
                    controller: c[i],
                    textAlign: TextAlign.right,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: InputDecoration(labelText: labels[i]),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(old == null ? 'Add' : 'Change'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final HydroRow row;
    if (old == null) {
      final (parsed, _) = _parse(c.map((x) => x.text.trim()).join('\t'));
      if (parsed.isEmpty) {
        if (mounted) toast(context, 'Please fill all 7 boxes with numbers.');
        return;
      }
      row = parsed.first;
    } else {
      final n = [for (final x in c) double.tryParse(x.text.trim().replaceAll(',', '.'))];
      if (n.any((v) => v == null)) {
        if (mounted) toast(context, 'Please fill all 7 boxes with numbers.');
        return;
      }
      row = HydroRow(draft: n[0]!, displacement: n[1]!, tpc: n[2]!, mctc: n[3]!, lcb: n[4]!, lcf: n[5]!, km: n[6]!);
    }
    _change(() {
      final byDraft = {for (final r in rows) r.draft: r};
      if (old != null) byDraft.remove(old.draft);
      byDraft[row.draft] = row;
      rows = byDraft.values.toList()..sort((a, b) => a.draft.compareTo(b.draft));
      problem = null;
    });
  }

  Future<bool> _leave() async {
    if (!_unsaved) return true;
    final what = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('The table has changes that are not saved'),
        content: const Text('Save them before you leave this page?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, 'stay'), child: const Text('Stay here')),
          TextButton(onPressed: () => Navigator.pop(ctx, 'leave'), child: const Text('Leave without saving')),
          FilledButton(onPressed: () => Navigator.pop(ctx, 'save'), child: const Text('Save')),
        ],
      ),
    );
    if (what == 'save') {
      await _save(); // leaves the page itself when the table is good
      return false;
    }
    return what == 'leave';
  }

  String _n(double v, int d) => v.toStringAsFixed(d);

  @override
  Widget build(BuildContext context) {
    final style = lbNum(
      Theme.of(context).textTheme.bodySmall?.copyWith(color: context.lb.c.text),
    );
    return PopScope(
      canPop: !_unsaved,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _leave()) nav.pop();
      },
      child: Scaffold(
      appBar: AppBar(
        title: const Text('Step 2: Hydrostatic table'),
        actions: [
          IconButton(
            tooltip: 'Undo the last change',
            icon: const Icon(Icons.undo),
            onPressed: _history.isEmpty ? null : undo,
          ),
          IconButton(
            tooltip: 'Save',
            icon: const Icon(Icons.save),
            onPressed: _save,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: LayoutBuilder(
            builder: (context, page) => Column(
            children: [
              // The guide and buttons never take more than about half the
              // page: on a small phone they scroll, and the table keeps its room.
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: page.maxHeight * 0.55),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: GuideCard(
                  pageKey: 'hydro',
                  prefs: widget.store.prefs,
                  setPref: widget.store.setPref,
                  steps: const [
                    ['Bring the table in. ', Icons.content_paste, 'Paste from Excel takes the whole table at once. ', Icons.add, 'Add row takes one line. Column order: draft, displacement, TPC, MCTC, LCB, LCF, KM (salt water).'],
                    ['Check each row against the booklet. ', Icons.edit_outlined, 'changes a row. ', Icons.delete_outline, 'deletes a row. A wrong click? ', Icons.undo, 'Undo brings it back.'],
                    ['Press ', Icons.save, 'Save table. Nothing is kept until you save.'],
                  ],
                  note: 'On joining, 0.5 m steps are enough; fill 0.1 m steps on the first sea passage.'
                      '${_plusFwd && !fromAP ? ' LCB and LCF will be converted from plus = forward.' : ''}',
                ),
              ),
              if (widget.store.ship!.lbp != null)
                CheckboxListTile(
                  value: fromAP,
                  onChanged: (v) => setState(() => fromAP = v ?? false),
                  title: const Text('My booklet gives LCB and LCF from the AP'),
                  subtitle: const Text('Tick before pasting. TrimStab converts them to midships.'),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: () => licence.premium ? _paste() : showPremium(context, feature: 'Paste from Excel'),
                      icon: const Icon(Icons.content_paste),
                      label: const Text('Paste from Excel'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _addRow,
                      icon: const Icon(Icons.add),
                      label: const Text('Add row'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _history.isEmpty ? null : undo,
                      icon: const Icon(Icons.undo),
                      label: const Text('Undo'),
                    ),
                    FilledButton.icon(
                      onPressed: _unsaved || rows.isEmpty ? _save : null,
                      icon: const Icon(Icons.save),
                      label: const Text('Save table'),
                    ),
                    if (_unsaved) const StatusChip(LbStatus.note('Changes not saved yet')),
                  ],
                ),
              ),
              if (signCheck != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: StatusChip(signCheck!),
                ),
              if (problem != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: StatusChip(LbStatus.error(problem!)),
                ),
                    ],
                  ),
                ),
              ),
              const Divider(),
              Expanded(
                child: rows.isEmpty
                    ? const Center(child: Text('No rows yet.'))
                    : LayoutBuilder(
                        builder: (context, box) {
                          const minTable =
                              600.0; // below this the columns scroll sideways
                          final w = box.maxWidth < minTable
                              ? minTable
                              : box.maxWidth;
                          return SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: SizedBox(
                              width: w,
                              child: ListView.separated(
                                itemCount: rows.length + 1,
                                separatorBuilder: (_, _) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, i) {
                                  if (i == 0) {
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 6,
                                      ),
                                      child: Row(
                                        children: [
                                          for (final h in [
                                            'Draft',
                                            'Displ',
                                            'TPC',
                                            'MCTC',
                                            'LCB',
                                            'LCF',
                                            'KM',
                                          ])
                                            Expanded(
                                              child: Text(
                                                h,
                                                textAlign: TextAlign.right,
                                                style: style.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          SizedBox(
                                            width: 120,
                                            child: Text(
                                              'Change / Delete',
                                              textAlign: TextAlign.center,
                                              style: Theme.of(context).textTheme.labelSmall,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }
                                  final r = rows[i - 1];
                                  return Padding(
                                    padding: const EdgeInsets.only(left: 16),
                                    child: Row(
                                      children: [
                                        for (final v in [
                                          _n(r.draft, 2),
                                          _n(r.displacement, 0),
                                          _n(r.tpc, 2),
                                          _n(r.mctc, 1),
                                          _n(r.lcb, 2),
                                          _n(r.lcf, 2),
                                          _n(r.km, 2),
                                        ])
                                          Expanded(
                                            child: Text(
                                              v,
                                              textAlign: TextAlign.right,
                                              style: style,
                                            ),
                                          ),
                                        SizedBox(
                                          width: 120,
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              IconButton(
                                                tooltip: 'Change this row',
                                                icon: const Icon(Icons.edit_outlined, size: 20),
                                                onPressed: () => _addRow(edit: i - 1),
                                              ),
                                              IconButton(
                                                tooltip: 'Delete this row (Undo brings it back)',
                                                icon: const Icon(Icons.delete_outline, size: 20),
                                                onPressed: () => _deleteRow(i - 1),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
          ),
        ),
      ),
      ),
    );
  }
}
