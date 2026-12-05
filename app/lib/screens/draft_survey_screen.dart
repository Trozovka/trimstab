import 'dart:async';
import 'premium_sheet.dart';
import '../services/licence.dart';
import '../services/survey_pdf.dart';
import '../main.dart' show appVersion;
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';

import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../survey_checks.dart';
import '../ui/components/components.dart';
import '../ui/theme/lb_theme.dart';
import '../ui/theme/tokens.dart';
import '../ui/theme_menu.dart';
import '../widgets.dart' show toast;

/// Draft survey: entries in walking order, inline checks, autosave after every
/// field, read back, then the result with the full working.
/// The arithmetic is all in core (draftSurvey, cargoBetween); this screen only
/// collects the figures and shows the answer.
class DraftSurveyScreen extends StatefulWidget {
  final Ship ship;
  final ShipStore? store;
  final bool? useKeypad; // null = phones and tablets yes, Windows no
  const DraftSurveyScreen({
    super.key,
    required this.ship,
    this.store,
    this.useKeypad,
  });
  @override
  State<DraftSurveyScreen> createState() => DraftSurveyScreenState();
}

enum SurveyKind { initial, finalSurvey }

/// No walking order set: the order of the boxes on the ship figure.
const defaultWalkOrder = markTabOrder;

/// Everything typed for one survey.
class SurveyEntries {
  final marks = {for (final p in MarkPos.values) p: DraftMarkInput()};
  final density = TextEditingController();
  final ded = {
    'ballast': TextEditingController(),
    'freshWater': TextEditingController(),
    'fuelOil': TextEditingController(),
    'dieselOil': TextEditingController(),
    'others': TextEditingController(),
  };
  static const dedNames = {
    'ballast': 'Ballast water',
    'freshWater': 'Fresh water',
    'fuelOil': 'Fuel oil',
    'dieselOil': 'Diesel / gas oil',
    'others': 'Others (lub oil, slops, stores)',
  };

  /// Expected drafts from the loadicator or the loading plan (optional).
  final expected = {for (final s in Station.values) s: TextEditingController()};

  Listenable get all => Listenable.merge([
    ...marks.values,
    density,
    ...ded.values,
    ...expected.values,
  ]);

  double? get deductibles {
    var sum = 0.0;
    for (final c in ded.values) {
      final v = lbParse(c.text);
      if (v == null || v < 0) return null;
      sum += v;
    }
    return sum;
  }

  Map<String, dynamic> toJson() => {
    'marks': {for (final e in marks.entries) e.key.name: e.value.toJson()},
    'density': density.text,
    'ded': {for (final e in ded.entries) e.key: e.value.text},
    'expected': {for (final e in expected.entries) e.key.name: e.value.text},
  };

  void load(Map<String, dynamic> j) {
    final m = (j['marks'] as Map?) ?? const {};
    for (final e in marks.entries) {
      final x = m[e.key.name];
      if (x is Map) e.value.loadJson(Map<String, dynamic>.from(x));
    }
    density.text = (j['density'] as String?) ?? '';
    final d = (j['ded'] as Map?) ?? const {};
    for (final e in ded.entries) {
      e.value.text = (d[e.key] as String?) ?? '';
    }
    final x = (j['expected'] as Map?) ?? const {};
    for (final e in expected.entries) {
      e.value.text = (x[e.key.name] as String?) ?? '';
    }
  }

  void clear() {
    for (final m in marks.values) {
      while (m.readings.length > 1) {
        m.removeReading(m.readings.length - 1);
      }
      final r = m.readings.first;
      r.metres.clear();
      r.feet.clear();
      r.inches.clear();
    }
    density.clear();
    for (final c in [...ded.values, ...expected.values]) {
      c.clear();
    }
  }

  void dispose() {
    for (final m in marks.values) {
      m.dispose();
    }
    density.dispose();
    for (final c in [...ded.values, ...expected.values]) {
      c.dispose();
    }
  }
}

class SurveyOutcome {
  final SurveyResult? result;
  final DraftReadings? readings;
  final List<String> missing;
  final String? problem;
  const SurveyOutcome({
    this.result,
    this.readings,
    this.missing = const [],
    this.problem,
  });
}

class DraftSurveyScreenState extends State<DraftSurveyScreen> {
  SurveyKind kind = SurveyKind.initial;
  final entries = {
    SurveyKind.initial: SurveyEntries(),
    SurveyKind.finalSurvey: SurveyEntries(),
  };
  int step = 0;
  final keypad = KeypadController();
  final surveyorFigure = TextEditingController();
  ({List<BreakdownRow> rows, String label, String value, String caption})? _shown;

  /// The report for the survey now on the result page, or null before there
  /// is a result. [details]: port, voyage, chiefOfficer, surveyor (optional).
  SurveyReport? report({Map<String, String> details = const {}, DateTime? when}) {
    final sh = _shown;
    if (sh == null || outcome(kind).result == null) return null;
    return SurveyReport(
      shipName: ship.name,
      imo: ship.imo ?? '',
      surveyTitle: kind == SurveyKind.initial ? 'Initial draft survey' : 'Final draft survey',
      when: when ?? DateTime.now(),
      port: details['port'] ?? '',
      voyage: details['voyage'] ?? '',
      chiefOfficer: details['chiefOfficer'] ?? '',
      surveyor: details['surveyor'] ?? '',
      density: e.density.text.trim(),
      deductibles: [
        for (final k in e.ded.keys) (SurveyEntries.dedNames[k]!, lbThousands(lbParse(e.ded[k]!.text) ?? 0, 1)),
        ('Total deductibles', lbThousands(e.deductibles ?? 0, 1)),
      ],
      resultLabel: sh.label,
      resultValue: sh.value,
      resultCaption: sh.caption,
      working: sh.rows,
      appVersion: appVersion,
    );
  }

  Future<void> _exportPdf() async {
    if (!licence.premium) {
      showPremium(context, feature: 'PDF report');
      return;
    }
    final saved = (widget.store?.prefs['reportDetails'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ?? <String, String>{};
    final c = {for (final k in const ['port', 'voyage', 'chiefOfficer', 'surveyor']) k: TextEditingController(text: saved[k] ?? '')};
    const names = {'port': 'Port and berth', 'voyage': 'Voyage number', 'chiefOfficer': 'Chief Officer', 'surveyor': 'Surveyor'};
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('PDF report'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('These lines are printed on the report. All are optional.'),
              for (final k in c.keys) Padding(padding: const EdgeInsets.only(top: 12), child: TextField(controller: c[k], decoration: InputDecoration(labelText: names[k]))),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Make the PDF')),
        ],
      ),
    );
    final details = {for (final k in c.keys) k: c[k]!.text.trim()};
    for (final x in c.values) {
      x.dispose();
    }
    if (go != true || !mounted) return;
    await widget.store?.setPref('reportDetails', details);
    final r = report(details: details);
    if (r == null) return;
    try {
      final file = await saveSurveyPdf(r, await buildSurveyPdf(r));
      if (!mounted) return;
      toast(context, 'Report saved: ${file.path}');
      if (!Platform.isAndroid) await launchUrl(Uri.file(file.path));
    } catch (_) {
      if (mounted) toast(context, 'The report could not be saved. Check the disk space and try again.');
    }
  }
  Timer? _saveTimer;
  bool _loaded = false;

  /// The mark open in the entry panel (phones and narrow panes).
  MarkPos? _editing;
  final _markFocus = {
    for (final p in MarkPos.values) p: FocusNode(debugLabel: 'draft ${p.name}'),
  };
  bool _panelShown = false; // set while the one-mark entry panel is on screen
  bool? _listLocal; // used when there is no store (tests)

  /// Phones: false = one mark at a time under the ship figure (the default),
  /// true = all six entry fields in one list, as before 1.3.
  bool get listMode =>
      (widget.store?.prefs['draftList'] as bool?) ?? _listLocal ?? false;

  Future<void> setListMode(bool v) async {
    _listLocal = v;
    await widget.store?.setPref('draftList', v);
    if (mounted) setState(() {});
  }

  /// The mark shown in the entry panel: the one tapped, else the next to read.
  MarkPos get editing => _editing ?? _nextMark() ?? walkOrder.first;

  /// Opens a mark for typing: on the drafts step, with its field in view.
  void openMark(MarkPos p) {
    if (step != 0) goStep(0);
    setState(() => _editing = p);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _markFocus[p]!.requestFocus();
      _keepInView();
    });
  }

  /// Next (+1) or previous (-1) mark, in the walking order.
  void stepMark(int by) {
    final order = walkOrder;
    final i = order.indexOf(editing) + by;
    if (i < 0) return;
    if (i >= order.length) {
      FocusManager.instance.primaryFocus?.unfocus(); // last mark: the keypad goes, "Next: Density" shows
      return;
    }
    openMark(order[i]);
  }

  /// After the keypad has come up, bring the field being typed into view.
  void _keepInView() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || step != 0) return;
      for (final n in _markFocus.values) {
        final ctx = n.context;
        if (n.hasFocus && ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            duration: Lb.motion,
            alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          );
        }
      }
    });
  }

  String? _cellValue(DraftMarkInput m) {
    final v = m.metres;
    if (v == null) return null;
    final plain = m.unit == DraftUnit.metres && m.readings.length == 1;
    return '${v.toStringAsFixed(plain ? Lb.observedDraftDecimals : 3)} m';
  }

  /// What the box of a mark shows on the ship figure.
  MarkState markState(SurveyEntries s, MarkPos p, {bool showNext = true}) {
    final st = markStatus(s, p);
    if (st?.kind == LbStatusKind.error) return MarkState.error;
    if (st?.kind == LbStatusKind.check) return MarkState.warning;
    if (s.marks[p]!.metres != null) return MarkState.done;
    return showNext && p == _nextMark() ? MarkState.next : MarkState.empty;
  }

  static const stepNames = [
    'Drafts',
    'Density',
    'Deductibles',
    'Read back',
    'Result',
  ];

  SurveyEntries get e => entries[kind]!;
  Ship get ship => widget.ship;

  List<MarkPos>? _walkLocal; // used when there is no store (tests)

  /// One order for everything: Next and Previous, the brass "Next" marker
  /// and Tab on Windows. Not set = the order of the boxes on the figure.
  Future<void> setWalkOrder(List<MarkPos> order) async {
    _walkLocal = List.of(order);
    await widget.store?.setPref('walkOrder', [for (final p in order) p.name]);
    if (mounted) setState(() {});
  }

  List<MarkPos> get walkOrder {
    if (widget.store == null && _walkLocal != null) return _walkLocal!;
    final saved = widget.store?.prefs['walkOrder'];
    if (saved is List && saved.length == 6) {
      final m = MarkPos.values.asNameMap();
      final out = [for (final n in saved) m[n]].whereType<MarkPos>().toList();
      if (out.toSet().length == 6) return out;
    }
    return defaultWalkOrder;
  }

  double get psLimit =>
      (widget.store?.prefs['psLimit'] as num?)?.toDouble() ?? 0.10;

  @override
  void initState() {
    super.initState();
    for (final s in entries.values) {
      s.all.addListener(_changed);
    }
    keypad.addListener(_keypadChanged);
    _load();
  }

  Future<void> _load() async {
    final j = await widget.store?.loadSurveyDraft();
    if (j != null && mounted) {
      for (final k in SurveyKind.values) {
        final x = j[k.name];
        if (x is Map) entries[k]!.load(Map<String, dynamic>.from(x));
      }
      kind = SurveyKind.values.asNameMap()[j['kind']] ?? SurveyKind.initial;
      step = ((j['step'] as num?)?.toInt() ?? 0).clamp(0, 4);
    }
    _loaded = true;
    if (mounted) setState(() {});
  }

  void _keypadChanged() {
    if (!mounted) return;
    setState(() {}); // the step line gives its room to the keypad
    _keepInView();
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    _scheduleSave();
  }

  /// Autosave shortly after every keystroke; also on step changes.
  void _scheduleSave() {
    if (!_loaded) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 300), _saveNow);
  }

  Future<void> _saveNow() async {
    await widget.store?.saveSurveyDraft({
      'kind': kind.name,
      'step': step,
      for (final k in SurveyKind.values) k.name: entries[k]!.toJson(),
    });
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _saveNow();
    for (final s in entries.values) {
      s.all.removeListener(_changed);
      s.dispose();
    }
    keypad.removeListener(_keypadChanged);
    keypad.dispose();
    for (final n in _markFocus.values) {
      n.dispose();
    }
    surveyorFigure.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ checks

  double get _upperDraft {
    final t = ship.hydroTable!;
    return ship.loadLines.summer ?? t.maxDraft;
  }

  double? get _lightDraft {
    try {
      return ship.lightship == null
          ? null
          : ship.hydroTable!.draftForDisplacement(ship.lightship!);
    } catch (_) {
      return null;
    }
  }

  static const _pairs = [
    (MarkPos.fwdPort, MarkPos.fwdStbd, 'forward'),
    (MarkPos.midPort, MarkPos.midStbd, 'midship'),
    (MarkPos.aftPort, MarkPos.aftStbd, 'aft'),
  ];

  LbStatus? markStatus(SurveyEntries s, MarkPos p) {
    final v = s.marks[p]!.metres;
    if (v == null) return null;
    final upper = _upperDraft;
    if (v <= 0) return const LbStatus.error('A draft must be more than 0 m.');
    if (v > upper + 0.5) {
      return LbStatus.error(
        '${v.toStringAsFixed(2)} m is deeper than this ship can float '
        '(${ship.loadLines.summer != null ? 'summer draft' : 'end of the hydrostatic table'} ${upper.toStringAsFixed(2)} m). Check the reading.',
      );
    }
    final light = _lightDraft;
    if (light != null && v < light - 1.5) {
      return LbStatus.check(
        '${v.toStringAsFixed(2)} m is well below the light ship draft (${light.toStringAsFixed(2)} m). Check the reading.',
      );
    }
    // Port / starboard difference, shown on the mark read second.
    for (final (a, b, name) in _pairs) {
      if (p != a && p != b) continue;
      final other = p == a ? b : a;
      final order = walkOrder;
      if (order.indexOf(p) < order.indexOf(other)) break;
      final o = s.marks[other]!.metres;
      if (o != null && (v - o).abs() > psLimit + 1e-9) {
        return LbStatus.check(
          'Port and starboard $name differ by ${(v - o).abs().toStringAsFixed(2)} m '
          '(limit ${psLimit.toStringAsFixed(2)} m). Check list or reading.',
        );
      }
    }
    final st = stationOf(p);
    if (farFromExpected(s, st)) {
      return const LbStatus.check(SurveyChecks.farFromExpected);
    }
    final fit = fitFinding(s);
    if (fit?.station == st) {
      return LbStatus.check(
        fit!.swapped ? SurveyChecks.maybeSwapped : SurveyChecks.doesNotFit,
      );
    }
    return null;
  }

  // ---- 1.3 checks: expected drafts, and a reading that doesn't fit ----

  double get expectedLimit =>
      (widget.store?.prefs['expectedLimit'] as num?)?.toDouble() ??
      _limitsLocal['expectedLimit'] ??
      SurveyChecks.defaultExpectedLimit;
  double get fitLimit =>
      (widget.store?.prefs['fitLimit'] as num?)?.toDouble() ??
      _limitsLocal['fitLimit'] ??
      SurveyChecks.defaultFitLimit;
  final _limitsLocal = <String, double>{}; // used when there is no store (tests)

  static const _stationMarks = {
    Station.fwd: (MarkPos.fwdPort, MarkPos.fwdStbd),
    Station.mid: (MarkPos.midPort, MarkPos.midStbd),
    Station.aft: (MarkPos.aftPort, MarkPos.aftStbd),
  };

  static Station stationOf(MarkPos p) => _stationMarks.entries
      .firstWhere((x) => x.value.$1 == p || x.value.$2 == p)
      .key;

  /// Mean of the two readings of a station, once both are in.
  double? stationMean(SurveyEntries s, Station st) {
    final (a, b) = _stationMarks[st]!;
    final x = s.marks[a]!.metres, y = s.marks[b]!.metres;
    return (x == null || y == null) ? null : (x + y) / 2;
  }

  /// A station whose mean is far from the expected draft typed for it.
  bool farFromExpected(SurveyEntries s, Station st) {
    final m = stationMean(s, st);
    if (m == null) return false;
    return SurveyChecks.farFrom(
      lbParse(s.expected[st]!.text),
      m,
      expectedLimit,
    );
  }

  /// The reading that doesn't fit the others, once all six are in.
  FitFinding? fitFinding(SurveyEntries s) {
    // all six typed (not draftsDone: that one asks markStatus, which asks here)
    if (s.marks.values.any((m) => m.metres == null)) return null;
    final mk = ship.marks!;
    final lbp = ship.lbp!;
    final midMean = stationMean(s, Station.mid)!;
    final midOff =
        ship.midMarkStepDraft != null && midMean <= ship.midMarkStepDraft!
        ? 0.0
        : mk.midAbaftMidships;
    return SurveyChecks.fit(
      port: {
        for (final e in _stationMarks.entries)
          e.key: s.marks[e.value.$1]!.metres!,
      },
      stbd: {
        for (final e in _stationMarks.entries)
          e.key: s.marks[e.value.$2]!.metres!,
      },
      xf: mk.fwdAbaftFP,
      xm: lbp / 2 + midOff,
      xa: lbp - mk.aftForwardOfAP,
      limit: fitLimit,
      sideLimit: psLimit,
    );
  }

  /// Shown under the ship when the three stations are not on one line and
  /// the readings do not show which station is the wrong one. (A station
  /// that is known is marked on its own boxes, see [markStatus].) The hog or
  /// sag figure itself is under the side view: one figure, at the
  /// perpendiculars.
  LbStatus? fitStatus(SurveyEntries s) {
    final f = fitFinding(s);
    if (f == null || f.station != null) return null;
    return const LbStatus.check(SurveyChecks.oneStationOff);
  }

  LbStatus? densityStatus(SurveyEntries s) {
    final d = lbParse(s.density.text);
    if (d == null) return null;
    if (d < 0.98 || d > 1.05) {
      return LbStatus.error(
        '${d.toStringAsFixed(3)} t/m3 cannot be dock water. Check the hydrometer reading.',
      );
    }
    if (d < 0.990 || d > 1.035) {
      return LbStatus.check(
        '${d.toStringAsFixed(3)} t/m3 is unusual (expected 0.990 to 1.035). Check the sample.',
      );
    }
    return const LbStatus.ok('Within 0.990 to 1.035 t/m3');
  }

  bool draftsDone(SurveyEntries s) => MarkPos.values.every(
    (p) =>
        s.marks[p]!.metres != null &&
        markStatus(s, p)?.kind != LbStatusKind.error,
  );
  bool densityDone(SurveyEntries s) =>
      lbParse(s.density.text) != null &&
      densityStatus(s)?.kind != LbStatusKind.error;
  bool dedDone(SurveyEntries s) => s.deductibles != null;

  SurveyOutcome outcome(SurveyKind k) {
    final s = entries[k]!;
    final missing = <String>[
      if (!draftsDone(s)) 'all six drafts',
      if (!densityDone(s)) 'dock water density',
      if (!dedDone(s)) 'every deductible (0 if none)',
    ];
    if (missing.isNotEmpty) return SurveyOutcome(missing: missing);
    final (readings, marks) = _readingsAndMarks(s);
    try {
      final r = draftSurvey(
        hydro: ship.hydroTable!,
        lbp: ship.lbp!,
        marks: marks,
        input: SurveyInput(
          readings: readings,
          density: lbParse(s.density.text)!,
          deductibles: s.deductibles!,
        ),
      );
      return SurveyOutcome(result: r, readings: readings);
    } on HydroRangeError catch (err) {
      return SurveyOutcome(problem: err.message, readings: readings);
    }
  }

  (DraftReadings, DraftMarks) _readingsAndMarks(SurveyEntries s) {
    final readings = DraftReadings(
      fwdPort: s.marks[MarkPos.fwdPort]!.metres!,
      fwdStbd: s.marks[MarkPos.fwdStbd]!.metres!,
      midPort: s.marks[MarkPos.midPort]!.metres!,
      midStbd: s.marks[MarkPos.midStbd]!.metres!,
      aftPort: s.marks[MarkPos.aftPort]!.metres!,
      aftStbd: s.marks[MarkPos.aftStbd]!.metres!,
    );
    var marks = ship.marks!;
    if (ship.midMarkStepDraft != null &&
        readings.mid <= ship.midMarkStepDraft!) {
      marks = DraftMarks(
        fwdAbaftFP: marks.fwdAbaftFP,
        midAbaftMidships: 0,
        aftForwardOfAP: marks.aftForwardOfAP,
      );
    }
    return (readings, marks);
  }

  /// The shape of the ship for the side view and the end view, as soon as
  /// all six readings are in. The drafts at the perpendiculars, the trim and
  /// the hog or sag are the figures of core's draftSurvey: they do not depend
  /// on the density or the deductibles, so before those are typed core is
  /// asked with standard salt water and no deductibles.
  ShipShape? shipShape(SurveyKind k) {
    final s = entries[k]!;
    if (!draftsDone(s)) return null;
    final (readings, marks) = _readingsAndMarks(s);
    try {
      final r = draftSurvey(
        hydro: ship.hydroTable!,
        lbp: ship.lbp!,
        marks: marks,
        input: SurveyInput(readings: readings, density: 1.025, deductibles: 0),
      );
      return ShipShape(
        fwd: r.fwdPerp,
        mid: r.midPerp,
        aft: r.aftPerp,
        trim: r.trueTrim,
        hogSag: r.hogSag,
        midPort: readings.midPort,
        midStbd: readings.midStbd,
        breadth: ship.beam,
      );
    } on HydroRangeError {
      return null; // the drafts are outside the table: the result card says so
    }
  }

  /// The two checking pictures in a card; nothing until all six drafts are in.
  List<Widget> _viewsCard({bool gapAbove = true}) {
    final shape = shipShape(kind);
    if (shape == null) return const [];
    return [
      if (gapAbove) const SizedBox(height: Lb.s2),
      SectionCard(children: [ShipViews(shape: shape)]),
    ];
  }

  // ------------------------------------------------------------ actions

  void goStep(int i) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => step = i.clamp(0, 4));
    _scheduleSave();
    if (step == 4) {
      final o = outcome(kind);
      if (o.result != null) {
        widget.store?.recordRun(
          Tool.draftSurvey,
          condition: _condition(o.result!),
        );
      }
    }
  }

  /// Kept for Trimming ("use last draft survey").
  Map<String, Object?> _extra(SurveyResult r) => {
        'fwdPerp': r.fwdPerp,
        'aftPerp': r.aftPerp,
        'density': lbParse(e.density.text),
        if (kind == SurveyKind.initial && ship.lightship != null) 'constant': shipsConstant(r, ship.lightship!),
      };

  String _condition(SurveyResult r) =>
      'Displacement ${lbThousands(r.displacement, 1)} mt, '
      'quarter mean ${r.quarterMean.toStringAsFixed(Lb.calcDraftDecimals)} m';

  Future<void> save() async {
    _saveTimer?.cancel();
    await _saveNow();
    final o = outcome(kind);
    if (o.result == null) {
      if (mounted) {
        toast(
          context,
          'Entries saved. Calculate first to keep a survey record.',
        );
      }
      return;
    }
    final r = o.result!;
    final path = await widget.store?.saveSurveyRecord({
      'ship': ship.name,
      'survey': kind == SurveyKind.initial ? 'initial' : 'final',
      'savedAt': DateTime.now().toIso8601String(),
      'entries': e.toJson(),
      'quarterMean': r.quarterMean,
      'displacement': r.displacement,
      'deductibles': e.deductibles,
      'netDisplacement': r.netDisplacement,
      if (lbParse(surveyorFigure.text) != null)
        'surveyorFigure': lbParse(surveyorFigure.text),
    });
    await widget.store?.recordRun(Tool.draftSurvey, condition: _condition(r), extra: _extra(r));
    if (mounted) {
      toast(context, path == null ? 'Saved.' : 'Survey record saved.');
    }
  }

  Future<void> _walkOrderDialog() async {
    final order = List.of(walkOrder);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Walking order'),
          content: SizedBox(
            width: 420,
            height: 6 * 64.0 + 40,
            child: Column(
              children: [
                Text(
                  'Drag to match your routine around the ship.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: Lb.s1),
                Expanded(
                  child: ReorderableListView(
                    buildDefaultDragHandles: true,
                    onReorderItem: (a, b) =>
                        setLocal(() => order.insert(b, order.removeAt(a))),
                    children: [
                      for (final (i, p) in order.indexed)
                        ListTile(
                          key: ValueKey(p),
                          leading: Text(
                            '${i + 1}',
                            style: Theme.of(ctx).textTheme.titleMedium,
                          ),
                          title: Text(markNames[p]!),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => setLocal(
                () => order
                  ..clear()
                  ..addAll(defaultWalkOrder),
              ),
              child: const Text('Reset'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await setWalkOrder(order);
    }
  }

  Future<void> _setLimit(String key, double v) async {
    _limitsLocal[key] = v;
    await widget.store?.setPref(key, v);
  }

  /// The three limits of the checks on the readings, in one place.
  Future<void> _limitDialog() async {
    final ps = TextEditingController(text: psLimit.toStringAsFixed(2));
    final ex = TextEditingController(text: expectedLimit.toStringAsFixed(2));
    final fit = TextEditingController(text: fitLimit.toStringAsFixed(2));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Check limits'),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NumberField(
                  label: 'Warn when port and starboard differ by more than',
                  unit: 'm',
                  controller: ps,
                ),
                const SizedBox(height: Lb.s2),
                NumberField(
                  label: 'Warn when a station is further from its expected draft than',
                  unit: 'm',
                  controller: ex,
                ),
                const SizedBox(height: Lb.s2),
                NumberField(
                  label: 'Warn when a station is off the line of the other two by more than',
                  unit: 'm',
                  controller: fit,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final a = lbParse(ps.text), b = lbParse(ex.text), c = lbParse(fit.text);
    if (a != null && a > 0) await widget.store?.setPref('psLimit', a);
    if (b != null && b > 0) await _setLimit('expectedLimit', b);
    if (c != null && c > 0) await _setLimit('fitLimit', c);
    if (mounted) setState(() {});
  }

  /// Expected drafts from the loadicator or the loading plan: optional.
  Future<void> _expectedDialog() async {
    final c = {
      for (final st in Station.values)
        st: TextEditingController(text: e.expected[st]!.text),
    };
    const labels = {
      Station.fwd: 'Expected forward draft',
      Station.mid: 'Expected midship draft',
      Station.aft: 'Expected aft draft',
    };
    final ok = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Expected drafts'),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'From the loadicator or the loading plan. Optional: leave them empty and nothing is checked.',
                  style: Theme.of(ctx).textTheme.bodyMedium,
                ),
                for (final st in Station.values) ...[
                  const SizedBox(height: Lb.s2),
                  NumberField(
                    label: labels[st]!,
                    unit: 'm',
                    controller: c[st]!,
                    required: false,
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'clear'),
            child: const Text('Clear'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'save'),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == null) return;
    for (final st in Station.values) {
      e.expected[st]!.text = ok == 'clear' ? '' : c[st]!.text.trim();
    }
    if (mounted) setState(() {});
  }

  /// One line at the top of the drafts step: opens the expected drafts.
  Widget _expectedRow() {
    String? v(Station st) {
      return lbParse(e.expected[st]!.text)?.toStringAsFixed(2);
    }

    final f = v(Station.fwd), m = v(Station.mid), a = v(Station.aft);
    final any = f != null || m != null || a != null;
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        key: const ValueKey('expected drafts'),
        style: TextButton.styleFrom(minimumSize: const Size(0, Lb.touch)),
        onPressed: _expectedDialog,
        icon: Icon(any ? Icons.edit_outlined : Icons.add),
        label: Text(
          any
              ? 'Expected: Fwd ${f ?? '-'}, Mid ${m ?? '-'}, Aft ${a ?? '-'} m'
              : 'Expected drafts (optional)',
        ),
      ),
    );
  }

  Future<void> _clearDialog() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Clear the ${kind == SurveyKind.initial ? 'initial' : 'final'} survey entries?',
        ),
        content: const Text(
          'Drafts, density and deductibles of this survey are emptied. The other survey is kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok == true) {
      e.clear();
      goStep(0);
    }
  }

  // ------------------------------------------------------------ layout

  bool get _keypadOn =>
      widget.useKeypad ??
      (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS));

  @override
  Widget build(BuildContext context) {
    final body = LayoutBuilder(
      builder: (context, box) =>
          box.maxWidth >= 900 ? _wide(context, box.maxWidth) : _narrow(context),
    );
    final scaffold = Scaffold(
      appBar: AppBar(
        title: const Text('Draft survey'),
        actions: [
          if (widget.store != null) ThemeMenuButton(store: widget.store!),
          PopupMenuButton<String>(
            tooltip: 'More',
            icon: Icon(
              Icons.more_vert,
              color: Theme.of(context).appBarTheme.foregroundColor,
            ),
            onSelected: (v) => switch (v) {
              'order' => _walkOrderDialog(),
              'limit' => _limitDialog(),
              'clear' => _clearDialog(),
              _ => null,
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'order',
                height: 56,
                child: Text('Walking order'),
              ),
              PopupMenuItem(
                value: 'limit',
                height: 56,
                child: Text('Check limits'),
              ),
              PopupMenuItem(
                value: 'clear',
                height: 56,
                child: Text('Clear this survey'),
              ),
            ],
          ),
        ],
      ),
      body: body,
      bottomNavigationBar: LayoutBuilder(
        builder: (context, box) {
          if (MediaQuery.sizeOf(context).width >= 900) {
            return const SizedBox.shrink();
          }
          return ListenableBuilder(
            listenable: keypad,
            builder: (context, _) => (_keypadOn && keypad.active != null)
                ? NumericKeypad(
                    controller: keypad,
                    onNext: () => step == 0 && _panelShown
                        ? stepMark(1)
                        : FocusManager.instance.primaryFocus?.nextFocus(),
                  )
                : _stickyBar(context),
          );
        },
      ),
    );
    final withKeys = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): save,
        const SingleActivator(LogicalKeyboardKey.keyS, meta: true): save,
      },
      child: Focus(autofocus: true, child: scaffold),
    );
    return _keypadOn
        ? KeypadScope(controller: keypad, child: withKeys)
        : withKeys;
  }

  Widget _kindSwitch() => SegmentedButton<SurveyKind>(
    showSelectedIcon: false,
    segments: const [
      ButtonSegment(value: SurveyKind.initial, label: Text('Initial')),
      ButtonSegment(value: SurveyKind.finalSurvey, label: Text('Final')),
    ],
    selected: {kind},
    onSelectionChanged: (v) {
      setState(() => kind = v.first);
      _scheduleSave();
    },
  );

  Widget _progress(BuildContext context) {
    final lb = context.lb;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Lb.s2, Lb.s2, Lb.s2, Lb.s1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Step ${step + 1} of 5  ·  ${stepNames[step]}',
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: Lb.s1),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: (step + 1) / 5,
              minHeight: 6,
              color: lb.c.accent,
              backgroundColor: lb.c.border,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stickyBar(BuildContext context) {
    final lb = context.lb;
    return Container(
      decoration: BoxDecoration(
        color: lb.c.background,
        border: Border(top: BorderSide(color: lb.c.border)),
      ),
      padding: const EdgeInsets.fromLTRB(Lb.s2, Lb.s1 + 4, Lb.s2, Lb.s2),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (step > 0) ...[
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(96, Lb.touchPrimary),
                ),
                onPressed: () => goStep(step - 1),
                child: const Text('Back'),
              ),
              const SizedBox(width: Lb.s2),
            ],
            Expanded(
              child: step < 4
                  ? FilledButton(
                      onPressed: () => goStep(step + 1),
                      child: Text(
                        step == 3
                            ? 'Calculate'
                            : 'Next: ${stepNames[step + 1]}',
                      ),
                    )
                  : FilledButton.icon(
                      onPressed: save,
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Save record'),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  /// Width from which a box on the ship can be the entry field itself
  /// (label, draft, m / ft-in switch, swell). Below it the boxes show the
  /// draft only and the entry panel opens under the figure.
  static const fullBoxesFrom = 520.0;

  Widget _guide() => GuideCard(
        pageKey: 'survey',
        prefs: widget.store?.prefs,
        setPref: widget.store?.setPref,
        steps: const [
          ['Read the six draft marks and type each one in its box on the ship. In swell, add more readings to a mark: the mean is used.'],
          ['Next: the dock water density, then the deductibles (ballast, fuel, fresh water) from your soundings.'],
          ['Read the figures back with the surveyor, then see the result with every line of the working. ', Icons.picture_as_pdf_outlined, 'makes the PDF report.'],
          ['Do the Initial survey first. The Final survey then gives the cargo figure. Your entries are kept as you type.'],
        ],
      );

  Widget _narrow(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      _panelShown = false;
      final typing = _keypadOn && keypad.active != null;
      if (step == 0 && !listMode && box.maxWidth - 2 * Lb.s2 < fullBoxesFrom) {
        return _narrowOneMark(context, box, typing);
      }
      return Column(
        children: [
          if (!typing) _progress(context),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(Lb.s2, Lb.s1, Lb.s2, Lb.s3),
              children: [
                Align(alignment: Alignment.centerLeft, child: _kindSwitch()),
                const SizedBox(height: Lb.s2),
                if (step == 0) ...[_guide(), _expectedRow(), const SizedBox(height: Lb.s1)],
                ..._stepBody(context, wide: false),
              ],
            ),
          ),
        ],
      );
    },
  );

  /// Height of a row of the ship figure on a phone: a good thumb target that
  /// grows a little with large text.
  double _cellHeight(BuildContext context) =>
      (58 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.25))
          .roundToDouble();

  /// Phones, drafts step: the ship figure stays at the top while the entry
  /// panel of one mark is filled under it, so the box being filled is always
  /// in view above the keypad.
  Widget _narrowOneMark(BuildContext context, BoxConstraints box, bool typing) {
    _panelShown = true;
    final c = context.lb.c;
    // Room for the field above the keypad: on a short phone the rows of the
    // ship go down to the smallest thumb size (48) while the keypad is up.
    const fieldRoom = 96.0;
    final room = box.maxHeight - (typing ? 0 : 70);
    var rowH = _cellHeight(context);
    if (typing && room < ShipGrid.fixedHeight(context, rowH) + Lb.s1 + fieldRoom) rowH = 48;
    final figureH = ShipGrid.fixedHeight(context, rowH) + Lb.s1;
    // On a very low screen (phone on its side) nothing is pinned: all scrolls.
    final pin = room >= figureH + fieldRoom;
    final figure = Container(
      color: c.background,
      padding: const EdgeInsets.fromLTRB(Lb.s2, 0, Lb.s2, Lb.s1),
      child: _compactGrid(context, rowHeight: rowH, hullWidth: 44),
    );
    return Column(
      children: [
        if (!typing) _progress(context),
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(Lb.s2, Lb.s1, Lb.s2, Lb.s1),
                sliver: SliverList.list(
                  children: [
                    Align(alignment: Alignment.centerLeft, child: _kindSwitch()),
                    const SizedBox(height: Lb.s2),
                    _guide(),
                    _expectedRow(),
                  ],
                ),
              ),
              if (pin)
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _FixedHeader(height: figureH, child: figure),
                )
              else
                SliverToBoxAdapter(child: SizedBox(height: figureH, child: figure)),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(Lb.s2, Lb.s1, Lb.s2, Lb.s3),
                sliver: SliverList.list(children: _entryPanel(context, phone: true)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The ship with small boxes: short label and draft. A tap opens the mark.
  Widget _compactGrid(
    BuildContext context, {
    double? rowHeight,
    double hullWidth = 44,
    bool large = false,
    bool showSelected = true,
  }) => ShipGrid(
    hullWidth: hullWidth,
    rowHeight: rowHeight,
    gap: 6,
    box: (context, p) => MarkCell(
      mark: p,
      value: _cellValue(e.marks[p]!),
      detail: large ? _cellDetail(e.marks[p]!) : null,
      state: markState(e, p, showNext: step == 0),
      selected: showSelected && step == 0 && _panelShown && p == editing,
      large: large,
      onTap: () => openMark(p),
    ),
  );

  String? _cellDetail(DraftMarkInput m) {
    if (m.metres == null) return 'not entered';
    if (m.readings.length > 1) return 'mean of ${m.filled}';
    if (m.unit == DraftUnit.feetInches) {
      final r = m.readings.first;
      return '${r.feet.text.trim()} ft ${r.inches.text.trim().isEmpty ? '0' : r.inches.text.trim()} in';
    }
    return null;
  }

  /// One mark at a time: its field with the m / ft-in switch and the swell
  /// readings, then Previous and Next in the walking order.
  List<Widget> _entryPanel(BuildContext context, {required bool phone}) {
    final p = editing;
    final order = walkOrder;
    final i = order.indexOf(p);
    final hs = fitStatus(e);
    return [
      SectionCard(
        children: [
          DraftInputField(
            key: ValueKey('panel ${kind.name} ${p.name}'),
            label: markNames[p]!,
            input: e.marks[p]!,
            highlighted: p == _nextMark(),
            status: markStatus(e, p),
            focusNode: _markFocus[p],
          ),
          const SizedBox(height: Lb.s1),
          Row(
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, Lb.touch),
                ),
                onPressed: i == 0 ? null : () => stepMark(-1),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Previous'),
              ),
              const SizedBox(width: Lb.s1),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, Lb.touch),
                  ),
                  onPressed: () => stepMark(1),
                  icon: Icon(i == 5 ? Icons.check : Icons.arrow_forward),
                  label: Text(
                    i == 5 ? 'Done' : 'Next: ${markShort[order[i + 1]]}',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      if (hs != null) ...[const SizedBox(height: Lb.s2), StatusChip(hs)],
      if (phone) ...[
        ..._viewsCard(),
        const SizedBox(height: Lb.s1),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setListMode(true),
            icon: const Icon(Icons.view_agenda_outlined),
            label: const Text('Show all six in one list'),
          ),
        ),
      ],
    ];
  }

  Widget _wide(BuildContext context, double width) {
    final lb = context.lb;
    final tt = Theme.of(context).textTheme;
    final showRight = step != 4 || width >= 1200;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left: steps
        Container(
          width: width >= 1200 ? 260 : 220,
          decoration: BoxDecoration(
            border: Border(right: BorderSide(color: lb.c.border)),
          ),
          child: ListView(
            padding: const EdgeInsets.all(Lb.s2),
            children: [
              _kindSwitch(),
              const SizedBox(height: Lb.s2),
              for (final (i, name) in stepNames.indexed)
                _stepTile(context, i, name),
              const SizedBox(height: Lb.s3),
              // On the drafts step the ship is in the main pane; on the
              // other steps a small one here shows the drafts (click = edit).
              if (step != 0) ...[
                _compactGrid(context, rowHeight: 58, hullWidth: 36, showSelected: false),
                const SizedBox(height: Lb.s2),
              ],
              Text(
                'Ctrl+S saves. Entries are also saved after every field.',
                style: tt.bodySmall,
              ),
            ],
          ),
        ),
        // Middle: current step
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(Lb.s3, step == 0 ? Lb.s2 : Lb.s3, Lb.s3, step == 0 ? Lb.s2 : Lb.s3),
            children: [
              // drafts step: the expected drafts sit on the heading line, so
              // the six boxes keep their room on a 1366 x 768 screen
              if (step == 0)
                Row(
                  children: [
                    Text(stepNames[step], style: tt.headlineSmall),
                    const Spacer(),
                    _expectedRow(),
                  ],
                )
              else
                Text(stepNames[step], style: tt.headlineSmall),
              SizedBox(height: step == 0 ? 0 : Lb.s2),
              ..._stepBody(context, wide: true),
              SizedBox(height: step == 0 ? Lb.s2 : Lb.s3),
              Row(
                children: [
                  if (step > 0)
                    OutlinedButton(
                      onPressed: () => goStep(step - 1),
                      child: const Text('Back'),
                    ),
                  const Spacer(),
                  if (step < 4)
                    FilledButton(
                      onPressed: () => goStep(step + 1),
                      child: Text(
                        step == 3
                            ? 'Calculate'
                            : 'Next: ${stepNames[step + 1]}',
                      ),
                    )
                  else
                    FilledButton.icon(
                      onPressed: save,
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Save record'),
                    ),
                ],
              ),
            ],
          ),
        ),
        // Right: live result (or read back while on the result step)
        if (showRight)
          Container(
            width: width >= 1400 ? 440 : (width >= 1200 ? 380 : 320),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: lb.c.border)),
            ),
            child: ListView(
              padding: const EdgeInsets.all(Lb.s3),
              children: [
                if (step == 4) ...[
                  Text('Read back', style: tt.titleLarge),
                  const SizedBox(height: Lb.s2),
                  ..._readBack(context, compact: true),
                ] else ...[
                  Text('Live result', style: tt.titleLarge),
                  const SizedBox(height: Lb.s2),
                  ..._resultBody(context, live: true),
                  // The guide is beside the ship, not above it, so that all
                  // six boxes fit a 1366 x 768 screen without scrolling.
                  if (step == 0) ...[const SizedBox(height: Lb.s2), _guide()],
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _stepTile(BuildContext context, int i, String name) {
    final lb = context.lb;
    final tt = Theme.of(context).textTheme;
    final done = switch (i) {
      0 => draftsDone(e),
      1 => densityDone(e),
      2 => dedDone(e),
      3 => draftsDone(e) && densityDone(e) && dedDone(e),
      _ => outcome(kind).result != null,
    };
    final selected = i == step;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected
            ? lb.c.accent.withValues(alpha: 0.14)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(Lb.radiusInput),
        child: InkWell(
          borderRadius: BorderRadius.circular(Lb.radiusInput),
          onTap: () => goStep(i),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Lb.touch),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: done ? lb.c.fill : Colors.transparent,
                    foregroundColor: done ? lb.c.onFill : lb.c.textSecondary,
                    child: done
                        ? const Icon(Icons.check, size: 16)
                        : Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: lb.c.border, width: 2),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${i + 1}',
                              style: tt.labelMedium?.copyWith(
                                color: lb.c.textSecondary,
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      name,
                      style: tt.bodyLarge?.copyWith(
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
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

  MarkPos? _nextMark() {
    for (final p in walkOrder) {
      if (e.marks[p]!.metres == null) return p;
    }
    return null;
  }

  // ------------------------------------------------------------ step bodies

  List<Widget> _stepBody(BuildContext context, {required bool wide}) =>
      switch (step) {
        0 => _drafts(context, wide: wide),
        1 => _density(context),
        2 => _deductibles(context),
        3 => [
          SectionCard(
            title: 'Read back to the surveyor',
            children: _readBack(context, compact: false),
          ),
        ],
        _ => _resultBody(context, live: false),
      };

  List<Widget> _drafts(BuildContext context, {required bool wide}) {
    final next = _nextMark();
    final hs = fitStatus(e);
    if (!wide && listMode) {
      // The list of 1.2: all six fields, in the walking order.
      return [
        for (final p in walkOrder) ...[
          SectionCard(
            children: [
              DraftInputField(
                label: markNames[p]!,
                input: e.marks[p]!,
                highlighted: p == next,
                status: markStatus(e, p),
                focusNode: _markFocus[p],
              ),
            ],
          ),
          const SizedBox(height: Lb.s2),
        ],
        if (hs != null) StatusChip(hs),
        ..._viewsCard(),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setListMode(false),
            icon: const Icon(Icons.directions_boat_outlined),
            label: const Text('Show the ship, one mark at a time'),
          ),
        ),
      ];
    }
    return [
      LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth >= fullBoxesFrom) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                _fullGrid(context, wideHull: box.maxWidth >= 640),
                if (hs != null) ...[const SizedBox(height: Lb.s2), StatusChip(hs)],
                // Windows has the two pictures in the right pane, beside the ship
                if (!wide) ..._viewsCard(),
              ],
            );
          }
          // A narrow pane (small window): the phone figure with the entry panel.
          _panelShown = true;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _compactGrid(context, rowHeight: _cellHeight(context), hullWidth: 44),
              const SizedBox(height: Lb.s2),
              ..._entryPanel(context, phone: false),
            ],
          );
        },
      ),
    ];
  }

  /// The ship with a full entry field in every box (Windows and tablets).
  /// Tab goes from draft to draft in the walking order.
  Widget _fullGrid(BuildContext context, {required bool wideHull}) {
    final c = context.lb.c;
    final next = _nextMark();
    final order = walkOrder;
    return FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: ShipGrid(
        hullWidth: wideHull ? 72 : 48,
        gap: Lb.s1,
        box: (context, p) {
          final st = markStatus(e, p);
          final edge = switch (markState(e, p)) {
            MarkState.error => c.error,
            MarkState.warning => c.warning,
            MarkState.next => c.brass,
            _ => c.border,
          };
          return FocusTraversalOrder(
            order: NumericFocusOrder(order.indexOf(p).toDouble()),
            child: FocusTraversalGroup(
              child: Container(
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(Lb.radiusCard),
                  border: Border.all(
                    color: edge,
                    width: edge == c.border ? 1 : 2,
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                child: DraftInputField(
                  key: ValueKey('box ${kind.name} ${p.name}'),
                  label: markNames[p]!,
                  input: e.marks[p]!,
                  highlighted: p == next,
                  status: st,
                  focusNode: _markFocus[p],
                  dense: true,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _density(BuildContext context) => [
    SectionCard(
      children: [
        NumberField(
          label: 'Density of dock water (hydrometer)',
          unit: 't/m3',
          controller: e.density,
          hint: 'e.g. 1.018',
          status: densityStatus(e),
        ),
      ],
    ),
  ];

  List<Widget> _deductibles(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final total = e.deductibles;
    return [
      SectionCard(
        children: [
          Text(
            'Enter 0 where there is none. An empty box is never taken as zero.',
            style: tt.bodySmall,
          ),
          const SizedBox(height: Lb.s2),
          for (final k in SurveyEntries.dedNames.keys) ...[
            NumberField(
              label: SurveyEntries.dedNames[k]!,
              unit: 'mt',
              controller: e.ded[k]!,
            ),
            const SizedBox(height: Lb.s2),
          ],
          const Divider(height: Lb.s3),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total deductibles',
                  style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                total == null ? '—' : '${lbThousands(total, 1)} mt',
                style: lbNum(
                  tt.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    ];
  }

  List<Widget> _readBack(BuildContext context, {required bool compact}) {
    final lb = context.lb;
    final tt = Theme.of(context).textTheme;
    final valueStyle = compact ? lbNum(tt.titleMedium) : tt.headlineMedium;
    Widget line(String k, String v, {bool missing = false}) => Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: lb.c.border)),
      ),
      padding: EdgeInsets.symmetric(vertical: compact ? 8 : 12),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: Lb.s2,
        children: [
          Text(k, style: tt.bodyLarge?.copyWith(color: lb.c.textSecondary)),
          Text(
            v,
            style: missing
                ? tt.bodyLarge?.copyWith(color: lb.c.error)
                : valueStyle,
          ),
        ],
      ),
    );
    final ded = e.deductibles;
    return [
      Text(
        kind == SurveyKind.initial ? 'Initial survey' : 'Final survey',
        style: tt.labelMedium?.copyWith(color: lb.c.textSecondary),
      ),
      const SizedBox(height: Lb.s1),
      _compactGrid(
        context,
        rowHeight: compact ? 64 : (88 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.3)).roundToDouble(),
        hullWidth: compact ? 36 : 48,
        large: !compact,
        showSelected: false,
      ),
      const SizedBox(height: Lb.s1),
      line(
        'Density',
        lbParse(e.density.text) == null
            ? 'not entered'
            : '${e.density.text.trim()} t/m3',
        missing: lbParse(e.density.text) == null,
      ),
      for (final k in SurveyEntries.dedNames.keys)
        line(
          SurveyEntries.dedNames[k]!,
          lbParse(e.ded[k]!.text) == null
              ? 'not entered'
              : '${e.ded[k]!.text.trim()} mt',
          missing: lbParse(e.ded[k]!.text) == null,
        ),
      line(
        'Total deductibles',
        ded == null ? 'incomplete' : '${lbThousands(ded, 1)} mt',
        missing: ded == null,
      ),
    ];
  }

  // ------------------------------------------------------------ result

  String _m5(double v) => v.toStringAsFixed(Lb.calcDraftDecimals);
  String _signed(double v, int d) => '${v >= 0 ? '+' : ''}${lbThousands(v, d)}';

  List<Widget> _resultBody(BuildContext context, {required bool live}) {
    final tt = Theme.of(context).textTheme;
    final o = outcome(kind);
    if (o.result == null) {
      return [
        SectionCard(
          children: [
            if (o.problem != null)
              StatusChip(LbStatus.error(o.problem!))
            else
              StatusChip(
                LbStatus.note('Still needed: ${o.missing.join(', ')}.'),
              ),
          ],
        ),
        ..._viewsCard(),
      ];
    }
    final r = o.result!;
    final initial = kind == SurveyKind.initial;
    final init = initial ? null : outcome(SurveyKind.initial).result;
    final cargo = init == null ? null : cargoBetween(init, r);

    final String heroLabel;
    final double heroValue;
    if (cargo != null) {
      heroLabel = cargo >= 0 ? 'Cargo loaded' : 'Cargo discharged';
      heroValue = cargo.abs();
    } else {
      heroLabel = 'Displacement';
      heroValue = r.displacement;
    }
    final constant = initial && ship.lightship != null
        ? shipsConstant(r, ship.lightship!)
        : null;
    final sign = ship.bookletPositiveForward ? -1.0 : 1.0;
    final rd = o.readings!;

    final rows = <BreakdownRow>[
      const BreakdownRow.heading('Observed drafts, mean of port and starboard'),
      BreakdownRow('Forward', rd.fwd.toStringAsFixed(3), 'm'),
      BreakdownRow('Midship', rd.mid.toStringAsFixed(3), 'm'),
      BreakdownRow('Aft', rd.aft.toStringAsFixed(3), 'm'),
      BreakdownRow(
        'Apparent trim',
        _signed(r.apparentTrim, Lb.calcDraftDecimals),
        'm',
      ),
      const BreakdownRow.heading('Corrections to perpendiculars'),
      BreakdownRow('Forward', _signed(r.fwdCorr, Lb.calcDraftDecimals), 'm'),
      BreakdownRow('Midship', _signed(r.midCorr, Lb.calcDraftDecimals), 'm'),
      BreakdownRow('Aft', _signed(r.aftCorr, Lb.calcDraftDecimals), 'm'),
      const BreakdownRow.heading('Drafts at perpendiculars'),
      BreakdownRow('Forward draft at FP', _m5(r.fwdPerp), 'm'),
      BreakdownRow('Midship draft', _m5(r.midPerp), 'm'),
      BreakdownRow('Aft draft at AP', _m5(r.aftPerp), 'm'),
      BreakdownRow(
        'True trim (+ by stern)',
        _signed(r.trueTrim, Lb.calcDraftDecimals),
        'm',
      ),
      BreakdownRow(
        r.hogSag >= 0 ? 'Sag' : 'Hog',
        _m5(r.hogSag.abs()),
        'm',
      ),
      BreakdownRow('Quarter mean draft', _m5(r.quarterMean), 'm', strong: true),
      const BreakdownRow.heading('Hydrostatics at quarter mean'),
      BreakdownRow(
        'Displacement from table (SW)',
        lbThousands(r.displacementTable, 1),
        'mt',
      ),
      BreakdownRow('TPC', r.tpc.toStringAsFixed(2), 't/cm'),
      BreakdownRow(
        'LCF (${ship.bookletPositiveForward ? '+ fwd' : '+ aft'} of midships)',
        _signed(r.lcf * sign, 3),
        'm',
      ),
      BreakdownRow('MCTC at QM + 0.5 m', r.mctcPlus.toStringAsFixed(1), 't-m'),
      BreakdownRow('MCTC at QM - 0.5 m', r.mctcMinus.toStringAsFixed(1), 't-m'),
      const BreakdownRow.heading('Displacement'),
      BreakdownRow('1st trim correction', _signed(r.firstTrimCorr, 2), 'mt'),
      BreakdownRow('2nd trim correction', _signed(r.secondTrimCorr, 2), 'mt'),
      BreakdownRow(
        'Displacement in salt water',
        lbThousands(r.displacementSW, 1),
        'mt',
      ),
      BreakdownRow('Density correction', _signed(r.densityCorr, 2), 'mt'),
      BreakdownRow(
        'Displacement',
        lbThousands(r.displacement, 1),
        'mt',
        strong: true,
      ),
      const BreakdownRow.heading('Net'),
      BreakdownRow('Less deductibles', _signed(-(e.deductibles ?? 0), 1), 'mt'),
      BreakdownRow(
        'Net displacement',
        lbThousands(r.netDisplacement, 1),
        'mt',
        strong: true,
      ),
      if (constant != null)
        BreakdownRow(
          'Constant (net less lightship)',
          lbThousands(constant, 1),
          'mt',
        ),
      if (init != null) ...[
        BreakdownRow(
          'Initial net displacement',
          lbThousands(init.netDisplacement, 1),
          'mt',
        ),
        BreakdownRow(heroLabel, lbThousands(heroValue, 1), 'mt', strong: true),
      ],
    ];
    // The PDF report prints exactly these lines.
    _shown = (
      rows: rows,
      label: heroLabel,
      value: lbThousands(heroValue, 1),
      caption: cargo != null
          ? 'Final net ${lbThousands(r.netDisplacement, 1)} mt less initial net ${lbThousands(init!.netDisplacement, 1)} mt'
          : 'Quarter mean ${_m5(r.quarterMean)} m, net ${lbThousands(r.netDisplacement, 1)} mt',
    );

    return [
      SectionCard(
        children: [
          ResultHero(
            label: heroLabel,
            value: lbThousands(heroValue, 1),
            unit: 'mt',
            caption: cargo != null
                ? 'Final net ${lbThousands(r.netDisplacement, 1)} mt less initial net ${lbThousands(init!.netDisplacement, 1)} mt'
                : 'Quarter mean ${_m5(r.quarterMean)} m, net ${lbThousands(r.netDisplacement, 1)} mt',
          ),
          if (!initial && init == null) ...[
            const SizedBox(height: Lb.s1),
            const StatusChip(
              LbStatus.note(
                'Fill the initial survey too, and the cargo figure appears here.',
              ),
            ),
          ],
          if (constant != null) ...[
            const SizedBox(height: Lb.s1),
            Text(
              'Constant ${lbThousands(constant, 1)} mt',
              style: lbNum(tt.titleMedium),
            ),
            if (constant < 0) ...[
              const SizedBox(height: Lb.s1),
              const StatusChip(
                LbStatus.check(
                  'A negative constant is not possible. Check the deductibles and the lightship figure.',
                ),
              ),
            ],
          ],
        ],
      ),
      ..._viewsCard(),
      const SizedBox(height: Lb.s2),
      SectionCard(
        children: [BreakdownTable(rows: rows, initiallyOpen: !live)],
      ),
      if (!live) ...[
        const SizedBox(height: Lb.s2),
        _compareCard(context, heroLabel, heroValue),
        const SizedBox(height: Lb.s2),
        _exportRow(context),
      ],
    ];
  }

  Widget _compareCard(BuildContext context, String heroLabel, double mine) {
    final tt = Theme.of(context).textTheme;
    final theirs = lbParse(surveyorFigure.text);
    LbStatus? st;
    String? diffText;
    if (theirs != null && theirs > 0) {
      final d = mine - theirs;
      final pct = d / theirs * 100;
      diffText = '${_signed(d, 1)} mt  (${_signed(pct, 2)} %)';
      st = pct.abs() <= 0.5
          ? const LbStatus.ok('Within 0.5 %, the usual draft survey tolerance.')
          : const LbStatus.check(
              'More than 0.5 % apart. Compare the working line by line.',
            );
    }
    return SectionCard(
      title: 'Compare with surveyor',
      children: [
        NumberField(
          label: "Surveyor's ${heroLabel.toLowerCase()}",
          unit: 'mt',
          controller: surveyorFigure,
          required: false,
          onChanged: (_) => setState(() {}),
        ),
        if (diffText != null) ...[
          const SizedBox(height: Lb.s2),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Difference (mine less theirs)',
                  style: tt.bodyMedium,
                ),
              ),
              Text(
                diffText,
                style: lbNum(
                  tt.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: Lb.s1),
          StatusChip(st!),
        ],
      ],
    );
  }

  Widget _exportRow(BuildContext context) {
    final lb = context.lb;
    final tt = Theme.of(context).textTheme;
    return Wrap(
      spacing: Lb.s2,
      runSpacing: Lb.s1,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          onPressed: outcome(kind).result == null ? null : _exportPdf,
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: const Text('PDF report'),
        ),
        if (!licence.premium) const ProTag(),
        Text(
          'A4 report with the full working and signature lines.',
          style: tt.bodySmall?.copyWith(color: lb.c.textSecondary),
        ),
      ],
    );
  }
}

/// A header of a fixed height that stays at the top of a scrolling page.
class _FixedHeader extends SliverPersistentHeaderDelegate {
  final double height;
  final Widget child;
  const _FixedHeader({required this.height, required this.child});
  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) =>
      SizedBox.expand(child: child);
  @override
  bool shouldRebuild(_FixedHeader old) => true;
}
