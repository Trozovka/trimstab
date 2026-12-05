/// The ship file: everything TrimStab knows about one ship, filled in step
/// by step. Saved as plain JSON so it opens on Windows and Android alike and
/// can be handed over to the relief officer.
library;

import 'dart:convert';

import 'draft_survey.dart';
import 'hydrostatics.dart';

const int shipFileVersion = 1;

enum CompartmentKind { hold, ballast, fuelOil, dieselOil, freshWater, other }

/// A cargo hold or a tank. Any number of each; the user adds, removes,
/// renames and reorders them freely.
class Compartment {
  final String id; // stable id, survives renames
  final String name; // e.g. "No.3 C. Hold", "DBT 2 P&S"
  final CompartmentKind kind;
  final double capacity; // m3
  final double lcg; // m from midships, + aft
  final double vcg; // m above keel
  final double maxFsm; // t-m, 0 for holds / pressed tanks
  final double? grainVhm; // m4, volumetric heeling moment from grain booklet (holds)

  const Compartment({
    required this.id,
    required this.name,
    required this.kind,
    this.capacity = 0,
    this.lcg = 0,
    this.vcg = 0,
    this.maxFsm = 0,
    this.grainVhm,
  });

  Compartment copyWith({String? name, CompartmentKind? kind, double? capacity, double? lcg,
          double? vcg, double? maxFsm, double? grainVhm}) =>
      Compartment(
        id: id,
        name: name ?? this.name,
        kind: kind ?? this.kind,
        capacity: capacity ?? this.capacity,
        lcg: lcg ?? this.lcg,
        vcg: vcg ?? this.vcg,
        maxFsm: maxFsm ?? this.maxFsm,
        grainVhm: grainVhm ?? this.grainVhm,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'kind': kind.name,
        'capacity': capacity,
        'lcg': lcg,
        'vcg': vcg,
        'maxFsm': maxFsm,
        if (grainVhm != null) 'grainVhm': grainVhm,
      };

  factory Compartment.fromJson(Map<String, dynamic> j) => Compartment(
        id: j['id'] as String,
        name: j['name'] as String,
        kind: CompartmentKind.values.byName(j['kind'] as String),
        capacity: (j['capacity'] as num? ?? 0).toDouble(),
        lcg: (j['lcg'] as num? ?? 0).toDouble(),
        vcg: (j['vcg'] as num? ?? 0).toDouble(),
        maxFsm: (j['maxFsm'] as num? ?? 0).toDouble(),
        grainVhm: (j['grainVhm'] as num?)?.toDouble(),
      );
}

class LoadLines {
  final double? summer, winter, tropical, fresh, tropicalFresh; // m
  final double? fwaMm; // fresh water allowance, mm
  const LoadLines({this.summer, this.winter, this.tropical, this.fresh, this.tropicalFresh, this.fwaMm});
  Map<String, dynamic> toJson() => {
        'summer': summer,
        'winter': winter,
        'tropical': tropical,
        'fresh': fresh,
        'tropicalFresh': tropicalFresh,
        'fwaMm': fwaMm,
      };
  factory LoadLines.fromJson(Map<String, dynamic> j) => LoadLines(
        summer: (j['summer'] as num?)?.toDouble(),
        winter: (j['winter'] as num?)?.toDouble(),
        tropical: (j['tropical'] as num?)?.toDouble(),
        fresh: (j['fresh'] as num?)?.toDouble(),
        tropicalFresh: (j['tropicalFresh'] as num?)?.toDouble(),
        fwaMm: (j['fwaMm'] as num?)?.toDouble(),
      );
}

class Ship {
  final String name;
  final String? imo;
  // Step 1: particulars
  final double? lbp, beam, lightship, lightshipKg;
  final DraftMarks? marks;
  /// Mid marks only off midships above this draft (some ships step the mark); null = always.
  final double? midMarkStepDraft;
  /// True if the ship's booklet measures LCG/LCB/LCF + FORWARD (converted on entry).
  final bool bookletPositiveForward;
  // Step 2
  final List<HydroRow> hydro;
  // Steps 3 and 4
  final List<Compartment> compartments;
  // Step 5
  final LoadLines loadLines;

  const Ship({
    required this.name,
    this.imo,
    this.lbp,
    this.beam,
    this.lightship,
    this.lightshipKg,
    this.marks,
    this.midMarkStepDraft,
    this.bookletPositiveForward = false,
    this.hydro = const [],
    this.compartments = const [],
    this.loadLines = const LoadLines(),
  });

  List<Compartment> get holds => compartments.where((c) => c.kind == CompartmentKind.hold).toList();
  List<Compartment> get tanks => compartments.where((c) => c.kind != CompartmentKind.hold).toList();

  HydroTable? get hydroTable => hydro.length >= 2 ? HydroTable(hydro) : null;

  /// What is still missing for a tool, in plain words (empty = ready).
  List<String> missingFor(Tool tool) {
    final m = <String>[];
    void need(bool ok, String what) {
      if (!ok) m.add(what);
    }

    need(lbp != null, 'Length between perpendiculars (Step 1)');
    switch (tool) {
      case Tool.draftSurvey:
        need(marks != null, 'Draft mark distances (Step 1)');
        need(lightship != null, 'Lightship (Step 1)');
        need(hydro.length >= 2, 'Hydrostatic table, at least 2 rows (Step 2)');
      case Tool.trimming:
        need(hydro.length >= 2, 'Hydrostatic table (Step 2)');
        need(holds.length >= 2, 'At least 2 holds with LCG (Step 3)');
      case Tool.arrival:
        need(hydro.length >= 2, 'Hydrostatic table (Step 2)');
        need(tanks.isNotEmpty, 'Fuel, diesel, fresh water and ballast tanks with LCG (Step 4)');
      case Tool.stability:
        need(lightship != null && lightshipKg != null, 'Lightship and its KG (Step 1)');
        need(hydro.length >= 2, 'Hydrostatic table with KM (Step 2)');
      case Tool.grain:
        need(holds.isNotEmpty && holds.every((h) => h.grainVhm != null),
            'Grain heeling moments for every hold (Step 3)');
        need(hydro.length >= 2, 'Hydrostatic table (Step 2)');
    }
    return m;
  }

  Ship copyWith({
    String? name,
    String? imo,
    double? lbp,
    double? beam,
    double? lightship,
    double? lightshipKg,
    DraftMarks? marks,
    double? midMarkStepDraft,
    bool? bookletPositiveForward,
    List<HydroRow>? hydro,
    List<Compartment>? compartments,
    LoadLines? loadLines,
  }) =>
      Ship(
        name: name ?? this.name,
        imo: imo ?? this.imo,
        lbp: lbp ?? this.lbp,
        beam: beam ?? this.beam,
        lightship: lightship ?? this.lightship,
        lightshipKg: lightshipKg ?? this.lightshipKg,
        marks: marks ?? this.marks,
        midMarkStepDraft: midMarkStepDraft ?? this.midMarkStepDraft,
        bookletPositiveForward: bookletPositiveForward ?? this.bookletPositiveForward,
        hydro: hydro ?? this.hydro,
        compartments: compartments ?? this.compartments,
        loadLines: loadLines ?? this.loadLines,
      );

  Map<String, dynamic> toJson() => {
        'loadbookShipFile': shipFileVersion,
        'name': name,
        'imo': imo,
        'lbp': lbp,
        'beam': beam,
        'lightship': lightship,
        'lightshipKg': lightshipKg,
        if (marks != null)
          'marks': {
            'fwdAbaftFP': marks!.fwdAbaftFP,
            'midAbaftMidships': marks!.midAbaftMidships,
            'aftForwardOfAP': marks!.aftForwardOfAP,
          },
        'midMarkStepDraft': midMarkStepDraft,
        'bookletPositiveForward': bookletPositiveForward,
        'hydro': [
          for (final r in hydro) [r.draft, r.displacement, r.tpc, r.mctc, r.lcb, r.lcf, r.km]
        ],
        'compartments': [for (final c in compartments) c.toJson()],
        'loadLines': loadLines.toJson(),
      };

  String toFileText() => const JsonEncoder.withIndent('  ').convert(toJson());

  factory Ship.fromFileText(String text) {
    final j = jsonDecode(text);
    if (j is! Map<String, dynamic> || j['loadbookShipFile'] == null) {
      throw const FormatException('This is not a TrimStab ship file.');
    }
    final v = j['loadbookShipFile'] as int;
    if (v > shipFileVersion) {
      throw const FormatException('This ship file was made by a newer TrimStab. Please update the app.');
    }
    double? d(String k) => (j[k] as num?)?.toDouble();
    final mk = j['marks'] as Map<String, dynamic>?;
    return Ship(
      name: j['name'] as String,
      imo: j['imo'] as String?,
      lbp: d('lbp'),
      beam: d('beam'),
      lightship: d('lightship'),
      lightshipKg: d('lightshipKg'),
      marks: mk == null
          ? null
          : DraftMarks(
              fwdAbaftFP: (mk['fwdAbaftFP'] as num).toDouble(),
              midAbaftMidships: (mk['midAbaftMidships'] as num).toDouble(),
              aftForwardOfAP: (mk['aftForwardOfAP'] as num).toDouble(),
            ),
      midMarkStepDraft: d('midMarkStepDraft'),
      bookletPositiveForward: j['bookletPositiveForward'] as bool? ?? false,
      hydro: [
        for (final r in (j['hydro'] as List? ?? const []))
          HydroRow(
            draft: (r[0] as num).toDouble(),
            displacement: (r[1] as num).toDouble(),
            tpc: (r[2] as num).toDouble(),
            mctc: (r[3] as num).toDouble(),
            lcb: (r[4] as num).toDouble(),
            lcf: (r[5] as num).toDouble(),
            km: (r[6] as num).toDouble(),
          )
      ],
      compartments: [
        for (final c in (j['compartments'] as List? ?? const []))
          Compartment.fromJson(c as Map<String, dynamic>)
      ],
      loadLines: j['loadLines'] == null
          ? const LoadLines()
          : LoadLines.fromJson(j['loadLines'] as Map<String, dynamic>),
    );
  }
}

enum Tool { draftSurvey, trimming, arrival, stability, grain }
