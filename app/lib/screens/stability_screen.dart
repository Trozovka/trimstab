import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../ui/components/components.dart';
import '../ui/theme/lb_theme.dart';
import '../ui/theme/tokens.dart';
import '../ui/theme_menu.dart';

/// Simple stability: KG from the loading condition, free surface correction,
/// GM, and the rolling period. Not a full intact stability (GZ) check.
/// The arithmetic is in core (simpleGM, rollingPeriod).
class StabilityScreen extends StatefulWidget {
  final Ship ship;
  final ShipStore? store;
  final bool? useKeypad;
  const StabilityScreen({super.key, required this.ship, this.store, this.useKeypad});
  @override
  State<StabilityScreen> createState() => StabilityScreenState();
}

/// One line of the condition: weight, VCG and (tanks) slack or not.
class CondLine {
  final String id; // compartment id, or 'constant' / 'other'
  final weight = TextEditingController();
  final vcg = TextEditingController();
  bool slack = false;
  CondLine(this.id, {double? vcg}) {
    if (vcg != null) this.vcg.text = vcg.toStringAsFixed(2);
  }
  void dispose() {
    weight.dispose();
    vcg.dispose();
  }

  Map<String, Object?> toJson() => {'w': weight.text, 'v': vcg.text, 's': slack};
  void load(Map<String, dynamic> j) {
    weight.text = (j['w'] as String?) ?? '';
    vcg.text = (j['v'] as String?) ?? vcg.text;
    slack = j['s'] == true;
  }
}

class StabilityScreenState extends State<StabilityScreen> {
  final density = TextEditingController(text: '1.025');
  final lwl = TextEditingController();
  late final Map<String, CondLine> lines = {
    for (final c in widget.ship.compartments) c.id: CondLine(c.id, vcg: c.vcg),
    'constant': CondLine('constant'),
    'other': CondLine('other'),
  };
  final keypad = KeypadController();
  Timer? _saveTimer;
  bool _loaded = false;

  Ship get ship => widget.ship;

  Listenable get _fields => Listenable.merge([density, lwl, for (final l in lines.values) ...[l.weight, l.vcg]]);

  static const minGm = 0.15; // IMO Intact Stability Code, general criterion (GM0)

  @override
  void initState() {
    super.initState();
    _fields.addListener(_changed);
    _load();
  }

  Future<void> _load() async {
    final j = await widget.store?.loadToolDraft('stability');
    _fields.removeListener(_changed);
    if (j != null) {
      density.text = (j['density'] as String?) ?? '1.025';
      lwl.text = (j['lwl'] as String?) ?? '';
      final ls = (j['lines'] as Map?) ?? const {};
      for (final e in lines.entries) {
        final x = ls[e.key];
        if (x is Map) e.value.load(Map<String, dynamic>.from(x));
      }
    } else {
      final k = widget.store?.lastConstant;
      if (k != null && k > 0) lines['constant']!.weight.text = k.toStringAsFixed(0);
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

  Future<void> _saveNow() async => widget.store?.saveToolDraft('stability', {
        'density': density.text,
        'lwl': lwl.text,
        'lines': {for (final e in lines.entries) e.key: e.value.toJson()},
      });

  void refresh() => setState(() {});

  @override
  void dispose() {
    _saveTimer?.cancel();
    _saveNow();
    _fields.removeListener(_changed);
    density.dispose();
    lwl.dispose();
    for (final l in lines.values) {
      l.dispose();
    }
    keypad.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ maths

  LbStatus? _densityStatus() {
    final d = lbParse(density.text);
    if (d == null) return null;
    if (d < 0.98 || d > 1.05) return LbStatus.error('${d.toStringAsFixed(3)} t/m3 cannot be sea or dock water.');
    if (d < 0.990 || d > 1.035) return LbStatus.check('${d.toStringAsFixed(3)} t/m3 is unusual (expected 0.990 to 1.035).');
    return null;
  }

  Compartment? _comp(String id) => ship.compartments.where((c) => c.id == id).firstOrNull;

  String _name(String id) => switch (id) {
        'constant' => 'Constant',
        'other' => 'Other weight',
        _ => _comp(id)?.name ?? id,
      };

  /// Weights that are filled in (weight > 0 with a VCG). Lines with only one
  /// of the two are reported, never silently dropped.
  ({List<(String, VWeight)> items, List<String> incomplete}) items() {
    final out = <(String, VWeight)>[];
    final bad = <String>[];
    for (final e in lines.entries) {
      final w = lbParse(e.value.weight.text), v = lbParse(e.value.vcg.text);
      if (w == null || w == 0) continue;
      if (v == null) {
        bad.add(_name(e.key));
        continue;
      }
      final c = _comp(e.key);
      final fsm = (c != null && c.kind != CompartmentKind.hold && e.value.slack) ? c.maxFsm : 0.0;
      out.add((_name(e.key), VWeight(w, v, fsm)));
    }
    return (items: out, incomplete: bad);
  }

  ({StabilityResult? r, double? draft, double? period, double? c, String? note, bool error, List<(String, VWeight)> items}) result() {
    final rho = lbParse(density.text);
    final it = items();
    if (rho == null || _densityStatus()?.kind == LbStatusKind.error) {
      return (r: null, draft: null, period: null, c: null, note: 'Still needed: water density.', error: false, items: it.items);
    }
    if (it.incomplete.isNotEmpty) {
      return (r: null, draft: null, period: null, c: null, note: 'Enter the VCG for: ${it.incomplete.join(', ')}.', error: true, items: it.items);
    }
    try {
      final r = simpleGM(
        hydro: ship.hydroTable!,
        lightship: ship.lightship!,
        lightshipKg: ship.lightshipKg!,
        items: [for (final x in it.items) x.$2],
        density: rho,
      );
      final draft = ship.hydroTable!.draftForDisplacement(r.displacement * 1.025 / rho);
      double? period, c;
      if (ship.beam != null && r.gm > 0) {
        final l = lbParse(lwl.text) ?? ship.lbp!;
        period = rollingPeriod(beam: ship.beam!, draft: draft, lwl: l, gm: r.gm);
        c = 0.373 + 0.023 * (ship.beam! / draft) - 0.043 * (l / 100); // shown in the working only
      }
      return (r: r, draft: draft, period: period, c: c, note: null, error: false, items: it.items);
    } on HydroRangeError catch (e) {
      return (r: null, draft: null, period: null, c: null, note: e.message, error: true, items: it.items);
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
        title: const Text('Stability (GM)'),
        actions: [if (widget.store != null) ThemeMenuButton(store: widget.store!), const SizedBox(width: Lb.s1)],
      ),
      body: LayoutBuilder(builder: (context, box) {
        final inputs = [
          GuideCard(pageKey: 'stability', prefs: widget.store?.prefs, setPref: widget.store?.setPref, steps: const [
            ['Type the weight in every hold and tank for this condition. The lightship comes from the ship details.'],
            ['Check the VCG of each weight. Slack tanks add their free surface from the tank list.'],
            ['GM is shown against the minimum, with the rolling period.'],
          ]),
          const SizedBox(height: Lb.s2),
          ..._inputs(context),
        ];
        final res = _result(context);
        if (box.maxWidth >= 900) {
          final lb = context.lb;
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: ListView(padding: const EdgeInsets.all(Lb.s3), children: inputs)),
            Container(
              width: box.maxWidth >= 1300 ? 480 : 400,
              decoration: BoxDecoration(border: Border(left: BorderSide(color: lb.c.border))),
              child: ListView(padding: const EdgeInsets.all(Lb.s3), children: res),
            ),
          ]);
        }
        // Phone: the answer first, then the condition to change.
        return ListView(padding: const EdgeInsets.all(Lb.s2), children: [...res, const SizedBox(height: Lb.s3), ...inputs]);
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
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Entries saved.')));
        },
      },
      child: Focus(autofocus: true, child: scaffold),
    );
    return _keypadOn ? KeypadScope(controller: keypad, child: withKeys) : withKeys;
  }

  Widget _row(BuildContext context, String id, {bool tank = false}) {
    final tt = Theme.of(context).textTheme;
    final l = lines[id]!;
    final c = _comp(id);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text(_name(id), style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w600))),
        if (tank && c != null && c.maxFsm > 0)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Text('Slack', style: tt.bodyMedium),
            const SizedBox(width: Lb.s1),
            Switch(
              value: l.slack,
              onChanged: (v) {
                setState(() => l.slack = v);
                _changed();
              },
            ),
          ]),
      ]),
      const SizedBox(height: Lb.s1),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: NumberField(label: 'Weight', unit: 'mt', controller: l.weight, required: false)),
        const SizedBox(width: Lb.s2),
        Expanded(child: NumberField(label: 'VCG above keel', unit: 'm', controller: l.vcg, required: false)),
      ]),
      if (tank && c != null && l.slack)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text('Free surface moment ${c.maxFsm.toStringAsFixed(0)} t-m (from Step 4)', style: tt.bodySmall),
        ),
    ]);
  }

  List<Widget> _group(BuildContext context, String title, List<String> ids, {bool tanks = false, String? note}) => [
        SectionCard(title: title, children: [
          if (note != null) ...[Text(note, style: Theme.of(context).textTheme.bodySmall), const SizedBox(height: Lb.s2)],
          for (final (i, id) in ids.indexed) ...[
            if (i > 0) const Divider(height: Lb.s4),
            _row(context, id, tank: tanks),
          ],
        ]),
        const SizedBox(height: Lb.s2),
      ];

  List<Widget> _inputs(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return [
      SectionCard(title: 'Water and ship', children: [
        NumberField(label: 'Water density', unit: 't/m3', controller: density, status: _densityStatus()),
        const SizedBox(height: Lb.s2),
        Text('Lightship ${lbThousands(ship.lightship!, 1)} mt, KG ${ship.lightshipKg!.toStringAsFixed(2)} m (Step 1)', style: tt.bodySmall),
      ]),
      const SizedBox(height: Lb.s2),
      if (ship.holds.isNotEmpty)
        ..._group(context, 'Cargo holds', [for (final h in ship.holds) h.id],
            note: 'VCG = centre of the cargo. The hold VCG is filled in; lower it for a part-filled hold.'),
      if (ship.tanks.isNotEmpty)
        ..._group(context, 'Tanks', [for (final t in ship.tanks) t.id], tanks: true,
            note: 'Turn on Slack for a tank that is neither full nor empty: its free surface is added.'),
      ..._group(context, 'Others', ['constant', 'other'], note: 'Constant from your last initial draft survey, if any. Enter its VCG.'),
      SectionCard(title: 'Rolling period', children: [
        NumberField(
          label: 'Length on the waterline (optional)',
          unit: 'm',
          controller: lwl,
          required: false,
          hint: 'LBP ${ship.lbp!.toStringAsFixed(2)} m is used if empty',
        ),
      ]),
    ];
  }

  // ------------------------------------------------------------ result

  List<Widget> _result(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    // What this figure is, said once where the answer is. The general note lives in Settings > About.
    final disclaimer = Text('A simple GM check, not the full intact stability criteria (GZ curve).', style: tt.bodySmall);
    final o = result();
    if (o.r == null) {
      return [
        SectionCard(children: [StatusChip(o.error ? LbStatus.error(o.note!) : LbStatus.note(o.note!))]),
        const SizedBox(height: Lb.s2),
        disclaimer,
      ];
    }
    final r = o.r!;
    final LbStatus gmStatus = r.gm <= 0
        ? const LbStatus.error('Negative GM: the ship is unstable in this condition. Stop and recheck.')
        : r.gm < minGm
            ? LbStatus.error('Below the ${minGm.toStringAsFixed(2)} m minimum GM of the IMO Intact Stability Code.')
            : LbStatus.ok('Above the ${minGm.toStringAsFixed(2)} m minimum GM (IMO Intact Stability Code).');
    final rows = <BreakdownRow>[
      const BreakdownRow.heading('Weights and vertical moments'),
      BreakdownRow('Lightship ${lbThousands(ship.lightship!, 1)} mt x ${ship.lightshipKg!.toStringAsFixed(2)} m',
          lbThousands(ship.lightship! * ship.lightshipKg!, 0), 't-m'),
      for (final (name, w) in o.items)
        BreakdownRow('$name ${lbThousands(w.tonnes, 1)} mt x ${w.vcg.toStringAsFixed(2)} m', lbThousands(w.tonnes * w.vcg, 0), 't-m'),
      BreakdownRow('Displacement', lbThousands(r.displacement, 1), 'mt', strong: true),
      BreakdownRow('Total vertical moment', lbThousands(r.kgSolid * r.displacement, 0), 't-m'),
      const BreakdownRow.heading('Centre of gravity'),
      BreakdownRow('KG (moment / displacement)', r.kgSolid.toStringAsFixed(3), 'm'),
      BreakdownRow('Free surface moments', lbThousands(r.fsc * r.displacement, 0), 't-m'),
      BreakdownRow('Free surface correction', r.fsc.toStringAsFixed(3), 'm'),
      BreakdownRow('KG corrected (fluid)', r.kgFluid.toStringAsFixed(3), 'm', strong: true),
      const BreakdownRow.heading('Metacentre'),
      BreakdownRow('Mean draft for this displacement', o.draft!.toStringAsFixed(Lb.calcDraftDecimals), 'm'),
      BreakdownRow('KM from the table', r.km.toStringAsFixed(3), 'm'),
      BreakdownRow('GM = KM - KG fluid', r.gm.toStringAsFixed(3), 'm', strong: true),
      if (o.period != null) ...[
        const BreakdownRow.heading('Rolling period, T = 2 C B / sqrt(GM)'),
        BreakdownRow('C = 0.373 + 0.023 B/d - 0.043 L/100', o.c!.toStringAsFixed(4), ''),
        BreakdownRow('Breadth B', ship.beam!.toStringAsFixed(2), 'm'),
        BreakdownRow('Rolling period', o.period!.toStringAsFixed(1), 's', strong: true),
      ],
    ];
    return [
      SectionCard(children: [
        ResultHero(label: 'GM (corrected for free surface)', value: r.gm.toStringAsFixed(2), unit: 'm', status: gmStatus),
        const SizedBox(height: Lb.s2),
        Row(children: [
          Expanded(child: _small(context, 'KG fluid', '${r.kgFluid.toStringAsFixed(2)} m')),
          Expanded(child: _small(context, 'KM', '${r.km.toStringAsFixed(2)} m')),
          Expanded(child: _small(context, 'Roll period', o.period == null ? '—' : '${o.period!.toStringAsFixed(1)} s')),
        ]),
        if (ship.beam == null) ...[
          const SizedBox(height: Lb.s1),
          const StatusChip(LbStatus.note('Enter the breadth in Step 1 to see the rolling period.')),
        ],
      ]),
      const SizedBox(height: Lb.s2),
      SectionCard(children: [BreakdownTable(rows: rows)]),
      const SizedBox(height: Lb.s2),
      disclaimer,
    ];
  }

  Widget _small(BuildContext context, String k, String v) {
    final lb = context.lb;
    final tt = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(k, style: tt.labelMedium?.copyWith(color: lb.c.textSecondary)),
      Text(v, style: lbNum(tt.titleMedium?.copyWith(fontWeight: FontWeight.w600))),
    ]);
  }
}
