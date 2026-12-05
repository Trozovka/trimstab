import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../ui/components/components.dart';
import '../ui/layout.dart';
import '../ui/theme/lb_theme.dart';
import '../ui/theme/tokens.dart';
import '../ui/theme_menu.dart';
import '../widgets.dart' show undoToast;

/// Trimming, three ways:
///  - Two holds: how much in each of any two holds to finish at a target trim.
///  - Holds and tanks: every hold and tank listed with a weight box (as on the
///    officer's COD sheet), plus free positions, and an optional change of
///    water density; gives the final drafts.
///  - Target draft: the mean draft to expect at the draft check before final
///    trimming (final displacement less trimming cargo, density, belt error).
/// The arithmetic is in core (trimTwoHolds, applyWeights, densityChange,
/// targetDraft). Textbook methods only.
class TrimmingScreen extends StatefulWidget {
  final Ship ship;
  final ShipStore? store;
  final bool? useKeypad;
  const TrimmingScreen({super.key, required this.ship, this.store, this.useKeypad});
  @override
  State<TrimmingScreen> createState() => TrimmingScreenState();
}

enum TrimMode { twoHolds, plan, target }

/// One weight: a hold or tank (compartmentId) or a free position (LCG).
class PlanLine {
  String? compartmentId;
  bool discharge = false;
  final tonnes = TextEditingController();
  final lcg = TextEditingController(); // free position only, booklet sign
  PlanLine([this.compartmentId]);
  void dispose() {
    tonnes.dispose();
    lcg.dispose();
  }

  Map<String, Object?> toJson() => {'c': compartmentId, 'd': discharge, 't': tonnes.text, 'l': lcg.text};
  void load(Map<String, dynamic> j) {
    discharge = j['d'] == true;
    tonnes.text = (j['t'] as String?) ?? '';
    lcg.text = (j['l'] as String?) ?? '';
  }
}

class TrimmingScreenState extends State<TrimmingScreen> {
  TrimMode mode = TrimMode.twoHolds;
  final fwd = TextEditingController();
  final aft = TextEditingController();
  final density = TextEditingController(text: '1.025');
  // two holds
  final cargo = TextEditingController();
  final targetTrim = TextEditingController(text: '0.00');
  bool discharge = false;
  String? holdA, holdB;
  // holds and tanks: one line per compartment, plus free positions
  late final Map<String, PlanLine> rows = {for (final c in widget.ship.compartments) c.id: PlanLine(c.id)};
  final extra = <PlanLine>[PlanLine()];
  final newDensity = TextEditingController();
  // target draft
  final finalDisp = TextEditingController();
  final trimCargo = TextEditingController();
  final belt = TextEditingController(text: '0');

  final keypad = KeypadController();
  Timer? _saveTimer;
  bool _loaded = false;

  Ship get ship => widget.ship;
  double get _sign => ship.bookletPositiveForward ? -1.0 : 1.0;
  List<Compartment> get holds => ship.holds;

  List<PlanLine> get _allLines => [...rows.values, ...extra];

  Listenable get _fields => Listenable.merge([
        fwd, aft, density, cargo, targetTrim, newDensity, finalDisp, trimCargo, belt,
        for (final l in _allLines) ...[l.tonnes, l.lcg],
      ]);

  @override
  void initState() {
    super.initState();
    if (holds.length >= 2) {
      holdA = holds.first.id;
      holdB = holds.last.id;
    }
    _fields.addListener(_changed);
    _load();
  }

  Future<void> _load() async {
    final j = await widget.store?.loadToolDraft('trimming');
    _fields.removeListener(_changed);
    if (j != null) {
      mode = TrimMode.values.asNameMap()[j['mode']] ?? TrimMode.twoHolds;
      String t(String k, [String d = '']) => (j[k] as String?) ?? d;
      fwd.text = t('fwd');
      aft.text = t('aft');
      density.text = t('density', '1.025');
      cargo.text = t('cargo');
      targetTrim.text = t('target', '0.00');
      newDensity.text = t('newDensity');
      finalDisp.text = t('finalDisp');
      trimCargo.text = t('trimCargo');
      belt.text = t('belt', '0');
      discharge = j['discharge'] == true;
      final ids = rows.keys.toSet();
      if (ids.contains(j['holdA'])) holdA = j['holdA'] as String;
      if (ids.contains(j['holdB'])) holdB = j['holdB'] as String;
      final r = (j['rows'] as Map?) ?? const {};
      for (final e in rows.entries) {
        final x = r[e.key];
        if (x is Map) e.value.load(Map<String, dynamic>.from(x));
      }
      final ex = (j['extra'] as List?) ?? const [];
      if (ex.isNotEmpty) {
        for (final l in extra) {
          l.dispose();
        }
        extra
          ..clear()
          ..addAll([for (final x in ex) PlanLine()..load(Map<String, dynamic>.from(x as Map))]);
      }
    } else if (fwd.text.isEmpty) {
      _useLastSurvey(quiet: true);
    }
    _fields.addListener(_changed);
    _loaded = true;
    if (mounted) setState(() {});
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    if (!_loaded) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 300), _saveNow);
  }

  Future<void> _saveNow() async => widget.store?.saveToolDraft('trimming', {
        'mode': mode.name,
        'fwd': fwd.text,
        'aft': aft.text,
        'density': density.text,
        'cargo': cargo.text,
        'target': targetTrim.text,
        'discharge': discharge,
        'holdA': holdA,
        'holdB': holdB,
        'rows': {for (final e in rows.entries) e.key: e.value.toJson()},
        'extra': [for (final l in extra) l.toJson()],
        'newDensity': newDensity.text,
        'finalDisp': finalDisp.text,
        'trimCargo': trimCargo.text,
        'belt': belt.text,
      });

  void _useLastSurvey({bool quiet = false}) {
    final d = widget.store?.lastPerpDrafts;
    if (d == null) {
      if (!quiet) _toast('No draft survey yet. Enter the present drafts.');
      return;
    }
    fwd.text = d.fwd.toStringAsFixed(Lb.calcDraftDecimals);
    aft.text = d.aft.toStringAsFixed(Lb.calcDraftDecimals);
    density.text = d.density.toStringAsFixed(3);
    if (!quiet) _toast('Drafts from the last draft survey${d.at == null ? '' : ' (${lbWhen(d.at!)})'}.');
  }

  void _toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  /// Redraw after entries are changed from outside (tests).
  void refresh() => setState(() {});

  void _relisten(void Function() f) {
    _fields.removeListener(_changed);
    f();
    _fields.addListener(_changed);
    _changed();
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _saveNow();
    _fields.removeListener(_changed);
    for (final c in [fwd, aft, density, cargo, targetTrim, newDensity, finalDisp, trimCargo, belt]) {
      c.dispose();
    }
    for (final l in _allLines) {
      l.dispose();
    }
    keypad.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ checks

  LbStatus? _draftStatus(TextEditingController c) {
    final v = lbParse(c.text);
    if (v == null) return null;
    if (v <= 0 || v > ship.hydroTable!.maxDraft + 1) {
      return LbStatus.error('${v.toStringAsFixed(2)} m is not a possible draft for this ship.');
    }
    return null;
  }

  LbStatus? _densityStatus(TextEditingController c) {
    final d = lbParse(c.text);
    if (d == null) return null;
    if (d < 0.98 || d > 1.05) return LbStatus.error('${d.toStringAsFixed(3)} t/m3 cannot be sea or dock water.');
    if (d < 0.990 || d > 1.035) return LbStatus.check('${d.toStringAsFixed(3)} t/m3 is unusual (expected 0.990 to 1.035).');
    return null;
  }

  Drafts? get _initial {
    final f = lbParse(fwd.text), a = lbParse(aft.text);
    if (f == null || a == null) return null;
    if (_draftStatus(fwd)?.kind == LbStatusKind.error || _draftStatus(aft)?.kind == LbStatusKind.error) return null;
    return Drafts(f, a);
  }

  double? _rhoOf(TextEditingController c) {
    final d = lbParse(c.text);
    return (d == null || _densityStatus(c)?.kind == LbStatusKind.error) ? null : d;
  }

  Compartment? _byId(String? id) => ship.compartments.where((c) => c.id == id).firstOrNull;

  // ------------------------------------------------------------ maths

  ({TwoHoldResult? r, Compartment? f, Compartment? a, String? note, bool error}) twoHolds() {
    final init = _initial, rho = _rhoOf(density), w = lbParse(cargo.text), tt = lbParse(targetTrim.text);
    final missing = [
      if (init == null) 'present drafts',
      if (rho == null) 'water density',
      if (w == null) 'cargo to ${discharge ? 'discharge' : 'load'}',
      if (tt == null) 'target trim',
    ];
    if (missing.isNotEmpty) return (r: null, f: null, a: null, note: 'Still needed: ${missing.join(', ')}.', error: false);
    final h1 = _byId(holdA), h2 = _byId(holdB);
    if (h1 == null || h2 == null || h1.id == h2.id) {
      return (r: null, f: null, a: null, note: 'Choose two different holds.', error: true);
    }
    if ((h1.lcg - h2.lcg).abs() < 1) {
      return (r: null, f: null, a: null, note: 'These two holds are at the same position. Choose holds further apart.', error: true);
    }
    final f = h1.lcg < h2.lcg ? h1 : h2, a = h1.lcg < h2.lcg ? h2 : h1;
    try {
      final r = trimTwoHolds(
        hydro: ship.hydroTable!,
        lbp: ship.lbp!,
        initial: init!,
        density: rho!,
        total: discharge ? -w! : w!,
        targetTrim: tt!,
        fwdHoldLcg: f.lcg,
        aftHoldLcg: a.lcg,
      );
      return (r: r, f: f, a: a, note: null, error: false);
    } on HydroRangeError catch (e) {
      return (r: null, f: f, a: a, note: e.message, error: true);
    }
  }

  ({WeightResult? r, DensityChangeResult? dc, List<Weight> weights, String? note, bool error}) plan() {
    final init = _initial, rho = _rhoOf(density);
    final weights = <Weight>[];
    final incomplete = <String>[];
    for (final (i, l) in _allLines.indexed) {
      final t = lbParse(l.tonnes.text);
      final c = _byId(l.compartmentId);
      final lcg = c?.lcg ?? (lbParse(l.lcg.text) == null ? null : lbParse(l.lcg.text)! * _sign);
      if (t == null || t == 0) continue;
      if (lcg == null) {
        incomplete.add('free line ${i - rows.length + 1}');
        continue;
      }
      weights.add(Weight(c?.name ?? 'Other ${i - rows.length + 1}', l.discharge ? -t : t, lcg));
    }
    final rho2 = newDensity.text.trim().isEmpty ? null : _rhoOf(newDensity);
    final missing = [
      if (init == null) 'present drafts',
      if (rho == null) 'water density',
      if (weights.isEmpty && rho2 == null) 'a weight or a new water density',
    ];
    if (missing.isNotEmpty) return (r: null, dc: null, weights: weights, note: 'Still needed: ${missing.join(', ')}.', error: false);
    if (incomplete.isNotEmpty) {
      return (r: null, dc: null, weights: weights, note: 'Enter the LCG for ${incomplete.join(', ')}.', error: true);
    }
    try {
      final r = applyWeights(hydro: ship.hydroTable!, lbp: ship.lbp!, initial: init!, density: rho!, weights: weights);
      DensityChangeResult? dc;
      if (rho2 != null && (rho2 - rho).abs() > 1e-9) {
        dc = densityChange(hydro: ship.hydroTable!, lbp: ship.lbp!, initial: r.finalDrafts, rho1: rho, rho2: rho2);
      }
      return (r: r, dc: dc, weights: weights, note: null, error: false);
    } on HydroRangeError catch (e) {
      return (r: null, dc: null, weights: weights, note: e.message, error: true);
    }
  }

  ({TargetDraftResult? r, String? note, bool error}) target() {
    final fd = lbParse(finalDisp.text), tc = lbParse(trimCargo.text), rho = _rhoOf(density), be = lbParse(belt.text) ?? 0;
    final missing = [
      if (fd == null) 'final displacement',
      if (tc == null) 'trimming cargo',
      if (rho == null) 'water density',
    ];
    if (missing.isNotEmpty) return (r: null, note: 'Still needed: ${missing.join(', ')}.', error: false);
    try {
      return (r: targetDraft(hydro: ship.hydroTable!, finalDisplacement: fd!, trimmingCargo: tc!, density: rho!, beltError: be), note: null, error: false);
    } on HydroRangeError catch (e) {
      return (r: null, note: e.message, error: true);
    }
  }

  // ------------------------------------------------------------ layout

  bool get _keypadOn =>
      widget.useKeypad ??
      (!kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS));

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      appBar: AppBar(
        title: const Text('Trimming'),
        actions: [if (widget.store != null) ThemeMenuButton(store: widget.store!), const SizedBox(width: Lb.s1)],
      ),
      body: LayoutBuilder(builder: (context, box) {
        final inputs = [
          GuideCard(pageKey: 'trimming', prefs: widget.store?.prefs, setPref: widget.store?.setPref, steps: const [
            ['Choose the question at the top. Two holds: how much to put in each to finish at the trim you want. Holds and tanks: the drafts after any loading or discharging. Target draft: where to stop for the draft check.'],
            ['Type the present drafts and the water density. "Last survey" fills them from your draft survey.'],
            ['The answer comes with the hydrostatics it used and every step, to check by hand.'],
          ]),
          const SizedBox(height: Lb.s2),
          ..._inputs(context),
        ];
        final result = _result(context);
        if (box.maxWidth >= 900) {
          final lb = context.lb;
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: ListView(padding: const EdgeInsets.all(Lb.s3), children: inputs)),
            Container(
              width: box.maxWidth >= 1300 ? 480 : 400,
              decoration: BoxDecoration(border: Border(left: BorderSide(color: lb.c.border))),
              child: ListView(padding: const EdgeInsets.all(Lb.s3), children: result),
            ),
          ]);
        }
        return ListView(padding: const EdgeInsets.all(Lb.s2), children: [...inputs, const SizedBox(height: Lb.s2), ...result]);
      }),
      bottomNavigationBar: _keypadOn
          ? ListenableBuilder(
              listenable: keypad,
              builder: (context, _) => keypad.active == null
                  ? const SizedBox.shrink()
                  : NumericKeypad(controller: keypad, onNext: () => FocusManager.instance.primaryFocus?.nextFocus()),
            )
          : null,
    );
    final withKeys = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): () {
          _saveNow();
          _toast('Entries saved.');
        },
      },
      child: Focus(autofocus: true, child: scaffold),
    );
    return _keypadOn ? KeypadScope(controller: keypad, child: withKeys) : withKeys;
  }

  static const _modeText = {
    TrimMode.twoHolds: 'How much to put in each of two holds to finish at the trim you want.',
    TrimMode.plan: 'Final drafts after loading or discharging in any holds and tanks, and in a different water density.',
    TrimMode.target: 'The mean draft to expect at the draft check, before the final trimming cargo.',
  };

  List<Widget> _inputs(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return [
      SegmentedButton<TrimMode>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: TrimMode.twoHolds, label: Text('Two holds')),
          ButtonSegment(value: TrimMode.plan, label: Text('Holds and tanks')),
          ButtonSegment(value: TrimMode.target, label: Text('Target draft')),
        ],
        selected: {mode},
        onSelectionChanged: (v) {
          setState(() => mode = v.first);
          _changed();
        },
      ),
      const SizedBox(height: Lb.s1),
      Text(_modeText[mode]!, style: tt.bodySmall),
      const SizedBox(height: Lb.s2),
      if (mode != TrimMode.target) ...[
        SectionCard(
          title: 'Present drafts',
          trailing: widget.store?.lastPerpDrafts == null
              ? null
              : TextButton.icon(onPressed: _useLastSurvey, icon: const Icon(Icons.history), label: const Text('Last survey')),
          children: [
            Text('At the perpendiculars (corrected), as in the draft survey working.', style: tt.bodySmall),
            const SizedBox(height: Lb.s2),
            _twoUp(
              NumberField(label: 'Forward', unit: 'm', controller: fwd, status: _draftStatus(fwd)),
              NumberField(label: 'Aft', unit: 'm', controller: aft, status: _draftStatus(aft)),
            ),
            const SizedBox(height: Lb.s2),
            NumberField(label: 'Water density', unit: 't/m3', controller: density, status: _densityStatus(density)),
          ],
        ),
        const SizedBox(height: Lb.s2),
      ],
      ...switch (mode) {
        TrimMode.twoHolds => _twoHoldInputs(context),
        TrimMode.plan => _planInputs(context),
        TrimMode.target => _targetInputs(context),
      },
    ];
  }

  Widget _twoUp(Widget a, Widget b) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: a),
        const SizedBox(width: Lb.s2),
        Expanded(child: b),
      ]);

  String _lcgText(Compartment c) {
    final v = c.lcg * _sign;
    final word = ship.bookletPositiveForward ? (v >= 0 ? 'fwd' : 'aft') : (v >= 0 ? 'aft' : 'fwd');
    return 'LCG ${v.abs().toStringAsFixed(2)} m $word';
  }

  Widget _holdPicker(String label, String? value, ValueChanged<String?> onChanged) {
    final lb = context.lb;
    final tt = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Text(label, style: tt.labelMedium?.copyWith(color: lb.c.textSecondary)),
      const SizedBox(height: 6),
      DropdownButtonFormField<String?>(
        initialValue: value,
        isExpanded: true,
        itemHeight: null,
        style: tt.bodyLarge,
        selectedItemBuilder: (_) => [
          for (final c in holds) Align(alignment: Alignment.centerLeft, child: Text(c.name, overflow: TextOverflow.ellipsis, maxLines: 1)),
        ],
        items: [
          for (final c in holds)
            DropdownMenuItem(
              value: c.id,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(c.name, style: tt.bodyLarge),
                  Text(_lcgText(c), style: tt.bodySmall),
                ]),
              ),
            ),
        ],
        onChanged: onChanged,
      ),
      if (_byId(value) != null)
        Padding(padding: const EdgeInsets.only(top: 4), child: Text(_lcgText(_byId(value)!), style: tt.bodySmall)),
    ]);
  }

  Widget _loadSwitch(bool value, ValueChanged<bool> onChanged) => SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: const [ButtonSegment(value: false, label: Text('Load')), ButtonSegment(value: true, label: Text('Discharge'))],
        selected: {value},
        onSelectionChanged: (v) {
          setState(() => onChanged(v.first));
          _changed();
        },
      );

  List<Widget> _twoHoldInputs(BuildContext context) {
    if (holds.length < 2) {
      return [const SectionCard(children: [StatusChip(LbStatus.note('Add at least two holds with their LCG (Ship, Step 3).'))])];
    }
    return [
      SectionCard(title: 'Cargo still to go', children: [
        Align(alignment: Alignment.centerLeft, child: _loadSwitch(discharge, (v) => discharge = v)),
        const SizedBox(height: Lb.s2),
        NumberField(label: discharge ? 'Cargo to discharge' : 'Cargo to load', unit: 'mt', controller: cargo),
        const SizedBox(height: Lb.s2),
        NumberField(
          label: 'Target trim (+ by stern, - by head)',
          unit: 'm',
          controller: targetTrim,
          allowNegative: true,
          hint: '0.00 = even keel',
        ),
      ]),
      const SizedBox(height: Lb.s2),
      SectionCard(title: 'Trimming holds', children: [
        _holdPicker('First hold', holdA, (v) {
          setState(() => holdA = v);
          _changed();
        }),
        const SizedBox(height: Lb.s2),
        _holdPicker('Second hold', holdB, (v) {
          setState(() => holdB = v);
          _changed();
        }),
        const SizedBox(height: Lb.s1),
        Text('Any two holds, in any order. The further apart, the less cargo it takes to trim.',
            style: Theme.of(context).textTheme.bodySmall),
      ]),
    ];
  }

  Widget _compRow(BuildContext context, Compartment c) {
    final tt = Theme.of(context).textTheme;
    final l = rows[c.id]!;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: Lb.s2,
        runSpacing: Lb.s1,
        children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(c.name, style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            Text(_lcgText(c), style: tt.bodySmall),
          ]),
          _loadSwitch(l.discharge, (v) => l.discharge = v),
        ],
      ),
      const SizedBox(height: Lb.s1),
      NumberField(label: 'Weight', unit: 'mt', controller: l.tonnes, required: false),
    ]);
  }

  List<Widget> _planInputs(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    Widget group(String title, List<Compartment> list) => Padding(
          padding: const EdgeInsets.only(bottom: Lb.s2),
          child: SectionCard(title: title, children: [
            for (final (i, c) in list.indexed) ...[
              if (i > 0) const Divider(height: Lb.s4),
              _compRow(context, c),
            ],
          ]),
        );
    return [
      Text('Fill only the weights that change. Empty boxes are left out.', style: tt.bodySmall),
      const SizedBox(height: Lb.s2),
      if (ship.holds.isNotEmpty) group('Cargo holds', ship.holds),
      if (ship.tanks.isNotEmpty) group('Tanks', ship.tanks),
      SectionCard(title: 'Other positions', children: [
        for (final (i, l) in extra.indexed) ...[
          if (i > 0) const Divider(height: Lb.s4),
          Row(children: [
            Expanded(child: Text('Other ${i + 1}', style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w600))),
            _loadSwitch(l.discharge, (v) => l.discharge = v),
            if (extra.length > 1)
              IconButton(
                tooltip: 'Remove this line (Undo brings it back)',
                icon: const Icon(Icons.delete_outline),
                onPressed: () {
                  final gone = extra[i];
                  _relisten(() => extra.removeAt(i));
                  undoToast(context, 'Line removed.', () => _relisten(() => extra.insert(i.clamp(0, extra.length), gone)));
                },
              ),
          ]),
          const SizedBox(height: Lb.s1),
          _twoUp(
            NumberField(label: 'Weight', unit: 'mt', controller: l.tonnes, required: false),
            NumberField(
              label: ship.bookletPositiveForward ? 'LCG (+ fwd)' : 'LCG (+ aft)',
              unit: 'm',
              controller: l.lcg,
              allowNegative: true,
              required: false,
            ),
          ),
        ],
        const SizedBox(height: Lb.s2),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => _relisten(() => extra.add(PlanLine())),
            icon: const Icon(Icons.add),
            label: const Text('Add position'),
          ),
        ),
      ]),
      const SizedBox(height: Lb.s2),
      SectionCard(title: 'Change of water density (optional)', children: [
        NumberField(
          label: 'New water density',
          unit: 't/m3',
          controller: newDensity,
          required: false,
          hint: 'e.g. sailing from the river (1.000) to sea (1.025)',
          status: _densityStatus(newDensity),
        ),
      ]),
    ];
  }

  List<Widget> _targetInputs(BuildContext context) => [
        SectionCard(title: 'Loading plan', children: [
          NumberField(label: 'Final displacement on completion', unit: 'mt', controller: finalDisp, hint: 'From the loading plan'),
          const SizedBox(height: Lb.s2),
          NumberField(label: 'Cargo kept for trimming', unit: 'mt', controller: trimCargo),
          const SizedBox(height: Lb.s2),
          NumberField(label: 'Dock water density', unit: 't/m3', controller: density, status: _densityStatus(density)),
          const SizedBox(height: Lb.s2),
          NumberField(
            label: 'Belt (shore scale) error',
            unit: 'mt',
            controller: belt,
            allowNegative: true,
            required: false,
            hint: '+ when the shore figure is more than actually loaded',
          ),
        ]),
      ];

  // ------------------------------------------------------------ result

  String _m5(double v) => v.toStringAsFixed(Lb.calcDraftDecimals);
  String _signed(double v, int d) => '${v >= 0 ? '+' : ''}${lbThousands(v, d)}';
  String _trimWords(double t) => t.abs() < 0.0005 ? 'even keel' : '${t.abs().toStringAsFixed(2)} m by the ${t > 0 ? 'stern' : 'head'}';

  List<BreakdownRow> _commonRows(WeightResult r) {
    final f = r.finalDrafts;
    return [
      const BreakdownRow.heading('Hydrostatics used'),
      BreakdownRow('Taken at draft (salt water)', _m5(r.hydroDraft), 'm'),
      BreakdownRow('TPC (in this water)', r.tpc.toStringAsFixed(2), 't/cm'),
      BreakdownRow('MCTC (in this water)', r.mctc.toStringAsFixed(1), 't-m'),
      BreakdownRow('LCF (${ship.bookletPositiveForward ? '+ fwd' : '+ aft'} of midships)', _signed(r.lcf * _sign, 3), 'm'),
      const BreakdownRow.heading('Change'),
      BreakdownRow('Total weight', _signed(r.totalWeight, 1), 'mt'),
      BreakdownRow('Sinkage (+ deeper)', _signed(r.sinkage, Lb.calcDraftDecimals), 'm'),
      BreakdownRow('Change of trim (+ by stern)', _signed(r.changeOfTrim, Lb.calcDraftDecimals), 'm'),
      const BreakdownRow.heading('Drafts'),
      BreakdownRow('Present forward', _m5(r.initial.fwd), 'm'),
      BreakdownRow('Present aft', _m5(r.initial.aft), 'm'),
      BreakdownRow('Final forward', _m5(f.fwd), 'm', strong: true),
      BreakdownRow('Final aft', _m5(f.aft), 'm', strong: true),
      BreakdownRow('Final mean', _m5(f.mean), 'm'),
      BreakdownRow('Final trim (+ by stern)', _signed(f.trim, Lb.calcDraftDecimals), 'm', strong: true),
    ];
  }

  Widget _drafts(BuildContext context, Drafts d, {String prefix = 'Final'}) {
    final lb = context.lb;
    final tt = Theme.of(context).textTheme;
    Widget one(String k, double v) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, style: tt.labelMedium?.copyWith(color: lb.c.textSecondary)),
            Text('${v.toStringAsFixed(2)} m', style: lbNum(tt.headlineMedium)),
          ]),
        );
    return Row(children: [one('$prefix forward', d.fwd), one('$prefix aft', d.aft)]);
  }

  List<Widget> _needs(({String? note, bool error}) o, Widget disclaimer) => [
        SectionCard(children: [StatusChip(o.error ? LbStatus.error(o.note!) : LbStatus.note(o.note!))]),
        const SizedBox(height: Lb.s2),
        disclaimer,
      ];

  List<Widget> _result(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    // The general note lives once in Settings > About.
    const Widget disclaimer = SizedBox.shrink();
    switch (mode) {
      case TrimMode.twoHolds:
        final o = twoHolds();
        if (o.r == null) return _needs((note: o.note, error: o.error), disclaimer);
        final r = o.r!, f = o.f!, a = o.a!;
        final impossible = discharge
            ? (r.fwdHoldTonnes > 0.05 || r.aftHoldTonnes > 0.05)
            : (r.fwdHoldTonnes < -0.05 || r.aftHoldTonnes < -0.05);
        final verb = discharge ? 'Discharge from' : 'Load in';
        final fin = r.check.finalDrafts;
        return [
          SectionCard(children: [
            ResultHero(label: '$verb ${f.name}', value: lbThousands(r.fwdHoldTonnes.abs(), 1), unit: 'mt'),
            const SizedBox(height: Lb.s2),
            ResultHero(label: '$verb ${a.name}', value: lbThousands(r.aftHoldTonnes.abs(), 1), unit: 'mt'),
            const SizedBox(height: Lb.s2),
            const Divider(),
            const SizedBox(height: Lb.s2),
            _drafts(context, fin),
            const SizedBox(height: Lb.s1),
            Text('Final trim ${_trimWords(fin.trim)}', style: tt.bodyMedium),
            if (impossible) ...[
              const SizedBox(height: Lb.s2),
              StatusChip(LbStatus.check(discharge
                  ? 'Not possible with these holds: one of them would have to load. Choose holds further apart or change the target trim.'
                  : 'Not possible with these holds: one of them would have to discharge. Choose holds further apart or change the target trim.')),
            ],
            const SizedBox(height: Lb.s1),
            const StatusChip(LbStatus.note('Check each hold can take this weight (capacity and tank top strength) before you order it.')),
          ]),
          const SizedBox(height: Lb.s2),
          SectionCard(children: [
            BreakdownTable(initiallyOpen: true, rows: [
              const BreakdownRow.heading('Split'),
              BreakdownRow('${f.name} (${_lcgText(f)})', _signed(r.fwdHoldTonnes, 1), 'mt'),
              BreakdownRow('${a.name} (${_lcgText(a)})', _signed(r.aftHoldTonnes, 1), 'mt'),
              ..._commonRows(r.check),
            ]),
          ]),
          const SizedBox(height: Lb.s2),
          disclaimer,
        ];
      case TrimMode.plan:
        final o = plan();
        if (o.r == null) return _needs((note: o.note, error: o.error), disclaimer);
        final r = o.r!;
        final fin = o.dc?.finalDrafts ?? r.finalDrafts;
        final rho2 = lbParse(newDensity.text);
        return [
          SectionCard(children: [
            ResultHero(
              label: o.dc == null ? 'Final trim' : 'Final trim in ${rho2!.toStringAsFixed(3)} t/m3',
              value: fin.trim.abs().toStringAsFixed(2),
              unit: fin.trim.abs() < 0.0005 ? 'm' : 'm by the ${fin.trim > 0 ? 'stern' : 'head'}',
            ),
            const SizedBox(height: Lb.s2),
            _drafts(context, fin),
            const SizedBox(height: Lb.s1),
            Text('Mean ${fin.mean.toStringAsFixed(2)} m, total ${_signed(r.totalWeight, 1)} mt', style: lbNum(tt.bodyMedium)),
          ]),
          const SizedBox(height: Lb.s2),
          SectionCard(children: [
            BreakdownTable(initiallyOpen: true, rows: [
              if (o.weights.isNotEmpty) ...[
                const BreakdownRow.heading('Weights and moments about the LCF'),
                for (final w in o.weights)
                  BreakdownRow('${w.name}: ${_signed(w.tonnes, 1)} mt', _signed(w.tonnes * (w.lcg - r.lcf), 0), 't-m'),
              ],
              ..._commonRows(r),
              if (o.dc != null) ...[
                BreakdownRow.heading('Change of density ${lbParse(density.text)!.toStringAsFixed(3)} to ${rho2!.toStringAsFixed(3)} t/m3'),
                BreakdownRow('Sinkage (+ deeper)', _signed(o.dc!.sinkage, Lb.calcDraftDecimals), 'm'),
                BreakdownRow('Change of trim (+ by stern)', _signed(o.dc!.changeOfTrim, Lb.calcDraftDecimals), 'm'),
                BreakdownRow('Forward in new water', _m5(o.dc!.finalDrafts.fwd), 'm', strong: true),
                BreakdownRow('Aft in new water', _m5(o.dc!.finalDrafts.aft), 'm', strong: true),
              ],
            ]),
          ]),
          const SizedBox(height: Lb.s2),
          disclaimer,
        ];
      case TrimMode.target:
        final o = target();
        if (o.r == null) return _needs((note: o.note, error: o.error), disclaimer);
        final r = o.r!;
        return [
          SectionCard(children: [
            ResultHero(
              label: 'Target mean draft at the draft check',
              value: r.targetDraft.toStringAsFixed(3),
              unit: 'm',
              caption: 'Midship draft, mean of port and starboard, before the trimming cargo',
            ),
            const SizedBox(height: Lb.s1),
            const StatusChip(LbStatus.note(
                'Assumes no hog or sag. With deflection the midship draft reads deeper (sag) or shallower (hog) than the mean.')),
          ]),
          const SizedBox(height: Lb.s2),
          SectionCard(children: [
            BreakdownTable(initiallyOpen: true, rows: [
              const BreakdownRow.heading('Displacement'),
              BreakdownRow('Final displacement on completion', lbThousands(r.finalDisplacement, 1), 'mt'),
              BreakdownRow('Less cargo kept for trimming', _signed(-r.trimmingCargo, 1), 'mt'),
              BreakdownRow('Displacement at the draft check', lbThousands(r.displacementAtCheck, 1), 'mt', strong: true),
              const BreakdownRow.heading('Draft'),
              BreakdownRow('Salt water draft from the table', _m5(r.draftSW), 'm'),
              BreakdownRow('Density allowance', _signed(r.draftInWater - r.draftSW, Lb.calcDraftDecimals), 'm'),
              BreakdownRow('Draft in the dock water', _m5(r.draftInWater), 'm'),
              if (r.beltError != 0) ...[
                BreakdownRow('Belt error', _signed(r.beltError, 1), 'mt'),
                BreakdownRow('Rise for the belt error', _signed(-r.beltSinkage, Lb.calcDraftDecimals), 'm'),
              ],
              BreakdownRow('Target mean draft', _m5(r.targetDraft), 'm', strong: true),
            ]),
          ]),
          const SizedBox(height: Lb.s2),
          disclaimer,
        ];
    }
  }
}
