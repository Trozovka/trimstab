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

/// Arrival drafts: departure drafts, less the fuel, diesel and fresh water used
/// on passage (taken from the tanks chosen), plus or minus ballast changes,
/// then into the water density of the arrival port. Compared with the port's
/// draft limit if given. Arithmetic in core (applyWeights, densityChange).
class ArrivalScreen extends StatefulWidget {
  final Ship ship;
  final ShipStore? store;
  final bool? useKeypad;
  const ArrivalScreen({super.key, required this.ship, this.store, this.useKeypad});
  @override
  State<ArrivalScreen> createState() => ArrivalScreenState();
}

/// One consumable: tonnes per day, from which tank.
class Consumable {
  final String key, name;
  final CompartmentKind kind;
  String? tankId;
  final perDay = TextEditingController();
  Consumable(this.key, this.name, this.kind);
}

class ArrivalScreenState extends State<ArrivalScreen> {
  final fwd = TextEditingController();
  final aft = TextEditingController();
  final depDensity = TextEditingController(text: '1.025');
  final arrDensity = TextEditingController(text: '1.025');
  final days = TextEditingController();
  final limit = TextEditingController();
  late final consumables = [
    Consumable('fo', 'Fuel oil', CompartmentKind.fuelOil),
    Consumable('do', 'Diesel / gas oil', CompartmentKind.dieselOil),
    Consumable('fw', 'Fresh water', CompartmentKind.freshWater),
  ];
  late final Map<String, TextEditingController> ballast = {for (final t in _ballastTanks) t.id: TextEditingController()};
  final Map<String, bool> ballastOut = {};
  final keypad = KeypadController();
  Timer? _saveTimer;
  bool _loaded = false;

  Ship get ship => widget.ship;
  double get _sign => ship.bookletPositiveForward ? -1.0 : 1.0;
  List<Compartment> get _ballastTanks => ship.tanks.where((t) => t.kind == CompartmentKind.ballast).toList();
  List<Compartment> _tanksOf(CompartmentKind k) => ship.tanks.where((t) => t.kind == k).toList();

  Listenable get _fields => Listenable.merge([fwd, aft, depDensity, arrDensity, days, limit, for (final c in consumables) c.perDay, ...ballast.values]);

  @override
  void initState() {
    super.initState();
    for (final c in consumables) {
      final list = _tanksOf(c.kind);
      if (list.isNotEmpty) c.tankId = list.first.id;
    }
    _fields.addListener(_changed);
    _load();
  }

  Future<void> _load() async {
    final j = await widget.store?.loadToolDraft('arrival');
    _fields.removeListener(_changed);
    if (j != null) {
      String t(String k, [String d = '']) => (j[k] as String?) ?? d;
      fwd.text = t('fwd');
      aft.text = t('aft');
      depDensity.text = t('dep', '1.025');
      arrDensity.text = t('arr', '1.025');
      days.text = t('days');
      limit.text = t('limit');
      final cs = (j['cons'] as Map?) ?? const {};
      for (final c in consumables) {
        final x = cs[c.key];
        if (x is Map) {
          c.perDay.text = (x['d'] as String?) ?? '';
          final id = x['t'] as String?;
          if (ship.tanks.any((tk) => tk.id == id)) c.tankId = id;
        }
      }
      final b = (j['ballast'] as Map?) ?? const {};
      for (final e in ballast.entries) {
        final x = b[e.key];
        if (x is Map) {
          e.value.text = (x['w'] as String?) ?? '';
          ballastOut[e.key] = x['o'] == true;
        }
      }
    } else {
      final d = widget.store?.lastPerpDrafts;
      if (d != null) {
        fwd.text = d.fwd.toStringAsFixed(Lb.calcDraftDecimals);
        aft.text = d.aft.toStringAsFixed(Lb.calcDraftDecimals);
        depDensity.text = d.density.toStringAsFixed(3);
      }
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

  Future<void> _saveNow() async => widget.store?.saveToolDraft('arrival', {
        'fwd': fwd.text,
        'aft': aft.text,
        'dep': depDensity.text,
        'arr': arrDensity.text,
        'days': days.text,
        'limit': limit.text,
        'cons': {for (final c in consumables) c.key: {'d': c.perDay.text, 't': c.tankId}},
        'ballast': {for (final e in ballast.entries) e.key: {'w': e.value.text, 'o': ballastOut[e.key] == true}},
      });

  void refresh() => setState(() {});

  @override
  void dispose() {
    _saveTimer?.cancel();
    _saveNow();
    _fields.removeListener(_changed);
    for (final c in [fwd, aft, depDensity, arrDensity, days, limit, for (final x in consumables) x.perDay, ...ballast.values]) {
      c.dispose();
    }
    keypad.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ maths

  LbStatus? _densityStatus(TextEditingController c) {
    final d = lbParse(c.text);
    if (d == null) return null;
    if (d < 0.98 || d > 1.05) return LbStatus.error('${d.toStringAsFixed(3)} t/m3 cannot be sea or dock water.');
    return null;
  }

  Compartment? _byId(String? id) => ship.compartments.where((c) => c.id == id).firstOrNull;

  ({WeightResult? r, DensityChangeResult? dc, List<Weight> weights, String? note, bool error}) result() {
    final f = lbParse(fwd.text), a = lbParse(aft.text), d1 = lbParse(depDensity.text), d2 = lbParse(arrDensity.text);
    final n = lbParse(days.text);
    final missing = [
      if (f == null || a == null) 'departure drafts',
      if (d1 == null || _densityStatus(depDensity)?.kind == LbStatusKind.error) 'departure density',
      if (d2 == null || _densityStatus(arrDensity)?.kind == LbStatusKind.error) 'arrival density',
      if (n == null) 'days on passage',
    ];
    if (missing.isNotEmpty) return (r: null, dc: null, weights: const [], note: 'Still needed: ${missing.join(', ')}.', error: false);
    final weights = <Weight>[];
    for (final c in consumables) {
      final perDay = lbParse(c.perDay.text);
      if (perDay == null || perDay == 0) continue;
      final tank = _byId(c.tankId);
      if (tank == null) {
        return (r: null, dc: null, weights: const [], note: 'Add a ${c.name.toLowerCase()} tank in Ship, Step 4, to take it from.', error: true);
      }
      weights.add(Weight('${c.name} from ${tank.name}', -perDay * n!, tank.lcg));
    }
    for (final e in ballast.entries) {
      final w = lbParse(e.value.text);
      if (w == null || w == 0) continue;
      final t = _byId(e.key)!;
      weights.add(Weight('Ballast ${t.name}', ballastOut[e.key] == true ? -w : w, t.lcg));
    }
    try {
      final r = applyWeights(hydro: ship.hydroTable!, lbp: ship.lbp!, initial: Drafts(f!, a!), density: d1!, weights: weights);
      DensityChangeResult? dc;
      if ((d2! - d1).abs() > 1e-9) {
        dc = densityChange(hydro: ship.hydroTable!, lbp: ship.lbp!, initial: r.finalDrafts, rho1: d1, rho2: d2);
      }
      return (r: r, dc: dc, weights: weights, note: null, error: false);
    } on HydroRangeError catch (e) {
      return (r: null, dc: null, weights: const [], note: e.message, error: true);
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
        title: const Text('Arrival drafts'),
        actions: [if (widget.store != null) ThemeMenuButton(store: widget.store!), const SizedBox(width: Lb.s1)],
      ),
      body: LayoutBuilder(builder: (context, box) {
        final inputs = [
          GuideCard(pageKey: 'arrival', prefs: widget.store?.prefs, setPref: widget.store?.setPref, steps: const [
            ['Type the departure drafts and the water density at departure.'],
            ['Passage: days at sea and what is used per day of fuel, diesel and fresh water, each from the tank you pick. Add ballast taken in or pumped out.'],
            ['Arrival port: the water density at the berth and, if there is one, the maximum draft allowed. The arrival drafts are checked against it.'],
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
        return ListView(padding: const EdgeInsets.all(Lb.s2), children: [...inputs, const SizedBox(height: Lb.s2), ...res]);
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
      bindings: {const SingleActivator(LogicalKeyboardKey.keyS, control: true): _saveNow},
      child: Focus(autofocus: true, child: scaffold),
    );
    return _keypadOn ? KeypadScope(controller: keypad, child: withKeys) : withKeys;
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

  List<Widget> _inputs(BuildContext context) {
    final lb = context.lb;
    final tt = Theme.of(context).textTheme;
    return [
      SectionCard(title: 'Departure', children: [
        Text('Drafts at the perpendiculars on sailing. Filled from the last draft survey when there is one.', style: tt.bodySmall),
        const SizedBox(height: Lb.s2),
        _twoUp(
          NumberField(label: 'Forward', unit: 'm', controller: fwd),
          NumberField(label: 'Aft', unit: 'm', controller: aft),
        ),
        const SizedBox(height: Lb.s2),
        NumberField(label: 'Water density at departure', unit: 't/m3', controller: depDensity, status: _densityStatus(depDensity)),
      ]),
      const SizedBox(height: Lb.s2),
      SectionCard(title: 'Passage', children: [
        NumberField(label: 'Days on passage', unit: 'days', controller: days),
        for (final c in consumables) ...[
          const Divider(height: Lb.s4),
          Text(c.name, style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: Lb.s1),
          NumberField(label: 'Used per day', unit: 'mt', controller: c.perDay, required: false),
          const SizedBox(height: Lb.s1),
          if (_tanksOf(c.kind).isEmpty)
            StatusChip(LbStatus.note('No ${c.name.toLowerCase()} tank in Step 4.'))
          else ...[
            Text('Taken from', style: tt.labelMedium?.copyWith(color: lb.c.textSecondary)),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: c.tankId,
              isExpanded: true,
              style: tt.bodyLarge,
              items: [for (final t in _tanksOf(c.kind)) DropdownMenuItem(value: t.id, child: Text('${t.name}  ·  ${_lcgText(t)}', overflow: TextOverflow.ellipsis))],
              onChanged: (v) {
                setState(() => c.tankId = v);
                _changed();
              },
            ),
          ],
        ],
      ]),
      const SizedBox(height: Lb.s2),
      if (_ballastTanks.isNotEmpty) ...[
        SectionCard(title: 'Ballast changes on passage', children: [
          Text('Fill only the tanks that change.', style: tt.bodySmall),
          for (final t in _ballastTanks) ...[
            const Divider(height: Lb.s4),
            Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: Lb.s2, runSpacing: Lb.s1, children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(t.name, style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                Text(_lcgText(t), style: tt.bodySmall),
              ]),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [ButtonSegment(value: false, label: Text('Take in')), ButtonSegment(value: true, label: Text('Pump out'))],
                selected: {ballastOut[t.id] == true},
                onSelectionChanged: (v) {
                  setState(() => ballastOut[t.id] = v.first);
                  _changed();
                },
              ),
            ]),
            const SizedBox(height: Lb.s1),
            NumberField(label: 'Weight', unit: 'mt', controller: ballast[t.id]!, required: false),
          ],
        ]),
        const SizedBox(height: Lb.s2),
      ],
      SectionCard(title: 'Arrival port', children: [
        NumberField(label: 'Water density at the arrival berth', unit: 't/m3', controller: arrDensity, status: _densityStatus(arrDensity)),
        const SizedBox(height: Lb.s2),
        NumberField(label: 'Maximum draft allowed (optional)', unit: 'm', controller: limit, required: false, hint: 'Port, channel or berth limit'),
      ]),
    ];
  }

  String _m5(double v) => v.toStringAsFixed(Lb.calcDraftDecimals);
  String _signed(double v, int d) => '${v >= 0 ? '+' : ''}${lbThousands(v, d)}';

  List<Widget> _result(BuildContext context) {
    final lb = context.lb;
    final tt = Theme.of(context).textTheme;
    // The general note lives once in Settings > About.
    const Widget disclaimer = SizedBox.shrink();
    final o = result();
    if (o.r == null) {
      return [
        SectionCard(children: [StatusChip(o.error ? LbStatus.error(o.note!) : LbStatus.note(o.note!))]),
        const SizedBox(height: Lb.s2),
        disclaimer,
      ];
    }
    final r = o.r!;
    final fin = o.dc?.finalDrafts ?? r.finalDrafts;
    final deepest = fin.fwd > fin.aft ? fin.fwd : fin.aft;
    final lim = lbParse(limit.text);
    LbStatus? limStatus;
    if (lim != null) {
      final margin = lim - deepest;
      limStatus = margin >= 0
          ? LbStatus.ok('${margin.toStringAsFixed(2)} m inside the ${lim.toStringAsFixed(2)} m limit.')
          : LbStatus.error('${(-margin).toStringAsFixed(2)} m deeper than the ${lim.toStringAsFixed(2)} m limit.');
    }
    Widget one(String k, double v) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, style: tt.labelMedium?.copyWith(color: lb.c.textSecondary)),
            Text('${v.toStringAsFixed(2)} m', style: lbNum(tt.headlineMedium)),
          ]),
        );
    return [
      SectionCard(children: [
        ResultHero(label: 'Deepest draft on arrival', value: deepest.toStringAsFixed(2), unit: 'm', status: limStatus),
        const SizedBox(height: Lb.s2),
        Row(children: [one('Forward', fin.fwd), one('Aft', fin.aft)]),
        const SizedBox(height: Lb.s1),
        Text('Mean ${fin.mean.toStringAsFixed(2)} m, trim ${fin.trim.abs().toStringAsFixed(2)} m ${fin.trim >= 0 ? 'by the stern' : 'by the head'}', style: tt.bodyMedium),
        const SizedBox(height: Lb.s1),
        const StatusChip(LbStatus.note('Allow for squat and the under-keel clearance the port and company require.')),
      ]),
      const SizedBox(height: Lb.s2),
      SectionCard(children: [
        BreakdownTable(rows: [
          const BreakdownRow.heading('Weights on passage'),
          for (final w in o.weights) BreakdownRow(w.name, _signed(w.tonnes, 1), 'mt'),
          BreakdownRow('Total', _signed(r.totalWeight, 1), 'mt', strong: true),
          const BreakdownRow.heading('In departure water'),
          BreakdownRow('Sinkage (+ deeper)', _signed(r.sinkage, Lb.calcDraftDecimals), 'm'),
          BreakdownRow('Change of trim (+ by stern)', _signed(r.changeOfTrim, Lb.calcDraftDecimals), 'm'),
          BreakdownRow('Forward', _m5(r.finalDrafts.fwd), 'm'),
          BreakdownRow('Aft', _m5(r.finalDrafts.aft), 'm'),
          if (o.dc != null) ...[
            const BreakdownRow.heading('Into arrival water'),
            BreakdownRow('Sinkage (+ deeper)', _signed(o.dc!.sinkage, Lb.calcDraftDecimals), 'm'),
            BreakdownRow('Change of trim (+ by stern)', _signed(o.dc!.changeOfTrim, Lb.calcDraftDecimals), 'm'),
          ],
          BreakdownRow('Arrival forward', _m5(fin.fwd), 'm', strong: true),
          BreakdownRow('Arrival aft', _m5(fin.aft), 'm', strong: true),
        ]),
      ]),
      const SizedBox(height: Lb.s2),
      disclaimer,
    ];
  }
}
