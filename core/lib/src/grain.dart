/// Grain stability by the ship's approved Grain Loading Manual
/// (International Grain Code, IMO Res. MSC.23(59), as amended by MSC.552(108)
/// in force 1 January 2026).
///
/// Phase 1 only: heeling moments from the booklet's volumetric heeling moments,
/// compared with the booklet's table of maximum allowable heeling moments, and
/// GM against the required minimum. No GZ curve (Phase 2).
///
/// Rules of this file:
///  - every figure comes from the booklet or from the Master; nothing is
///    estimated. Where the booklet has no figure the calculation stops and says so;
///  - no extrapolation outside the allowable moment table;
///  - every result carries its full working ([GrainStep]) in the order of the
///    official forms, so it can be followed by hand;
///  - units are the booklet's own. Nothing is converted here.
///
/// The result is an aid to the Master and must be checked against the ship's
/// approved grain loading manual.
library;

import 'dart:math' as m;

/// The grain tool's note. John, 2 Dec 2026: shown ONCE (About), like every other
/// disclaimer in the apps; one line may also stand on a printed sheet.
const grainAidNote = 'An aid to the Master. Check every figure against the ship\'s approved grain loading manual.';

/// Items that could not be verified from an official source when this was
/// written. Each is marked here and must be confirmed by the Master before the
/// part of the tool that depends on it is trusted.
const grainToBeConfirmedByTheMaster = <String>[
  'Canada: the fields of Transport Canada forms 82-0579A and 82-0579B (form not read).',
  'Australia: whether the AMSA stability form is number 225 or 226 (web page and PDF footer disagree).',
  'Australia: AMSA notice periods before loading and before sailing after part discharge.',
  'Grain Code: exact wording of clauses B 2 to B 6 and of the A 9 formula (source text was not readable).',
  'Secured or overstowed surfaces (SEC): which heeling moment and factor the ship\'s booklet gives for them.',
  'NCB Form 7 (Jan26): line order and labels (not confirmed from an official copy; the 07/06 order is used).',
];

/// How a hold is loaded. Codes as on the NCB form.
enum GrainStow {
  filledTrimmed('F-T', 'Filled, trimmed'),
  filledUntrimmed('F-UT', 'Filled, ends untrimmed'),

  /// Grain Code A 10.4 (from 1 January 2026): specially suitable hold, filled
  /// to the hatch end beams, ends untrimmed. Only with the booklet's own figure.
  inCoamingUntrimmed('IC-UT', 'In the coaming, ends untrimmed (A 10.4)'),
  partlyFilled('PF', 'Partly filled'),

  /// Secured or overstowed surface. To be confirmed by the Master: moment and
  /// factor are entered from the booklet, never assumed.
  secured('SEC', 'Secured or overstowed'),
  empty('', 'Empty');

  final String code, label;
  const GrainStow(this.code, this.label);
}

/// Which vertical centre the booklet uses for a filled hold.
/// V = volumetric centre of the whole compartment. C = centre allowing for the
/// underdeck voids (then the heeling moment is multiplied by 1.06).
enum GrainCentres { v, c }

class GrainError implements Exception {
  final String code, message;
  const GrainError(this.code, this.message);
  @override
  String toString() => message;
}

/// One line of working: what it is, how it was got, and the figure.
class GrainStep {
  final String label, formula;
  final double? value;
  final String unit;
  final int decimals;
  const GrainStep(this.label, this.formula, this.value, this.unit, {this.decimals = 1});
  String get text => value == null ? '' : value!.toStringAsFixed(decimals);
}

class GrainHold {
  final String name;
  final GrainStow stow;
  final double cubicFull; // full trimmed grain cubic, from the booklet
  final double cubicUsed; // = cubicFull for a filled hold
  final double vcg; // of the grain, from the booklet
  /// Volumetric heeling moment for this hold, this condition and this ullage,
  /// from the booklet. null = the booklet has no figure.
  final double? vhm;
  final double sf; // stowage factor of the grain in this hold
  /// The stowage factor used for the heeling moment, when the officer entered a
  /// different one from [sf]. It should be the same; a difference is flagged.
  final double? sfForMoment;
  final GrainCentres? centres; // filled holds: V or C. null = not stated
  /// true = the booklet says its moments already include the correction for
  /// the vertical shift; false = they do not; null = not known (must be asked).
  final bool? momentsAlreadyCorrected;
  final bool speciallySuitable;
  /// SEC only: the factor the booklet gives. Never assumed.
  final double? securedFactor;

  const GrainHold({
    required this.name,
    required this.stow,
    this.cubicFull = 0,
    this.cubicUsed = 0,
    this.vcg = 0,
    this.vhm,
    this.sf = 0,
    this.sfForMoment,
    this.centres,
    this.momentsAlreadyCorrected,
    this.speciallySuitable = false,
    this.securedFactor,
  });
}

/// The multiplier on the heeling moment (Grain Code B 1.3, B 1.5 as amended).
///  1.00  filled, V centres;  1.06  filled, C centres;
///  1.12  partly filled, and the A 10.4 condition;
///  1.00  when the booklet's moments already include the correction.
/// Throws when the booklet flag needed to choose is missing: it must be asked.
({double factor, String why}) grainFactor(GrainHold h) {
  if (h.stow == GrainStow.empty) return (factor: 0, why: 'empty hold');
  if (h.momentsAlreadyCorrected == null) {
    throw GrainError('ask-corrected', '${h.name}: say whether the booklet\'s heeling moments already include the vertical shift correction (yes or no).');
  }
  if (h.stow == GrainStow.secured) {
    if (h.securedFactor == null) {
      throw GrainError('ask-secured', '${h.name}: secured or overstowed. Enter the factor the booklet gives for this surface. To be confirmed by the Master.');
    }
    return (factor: h.securedFactor!, why: 'secured surface, factor from the booklet (to be confirmed by the Master)');
  }
  if (h.momentsAlreadyCorrected!) return (factor: 1.00, why: 'booklet moments already corrected');
  switch (h.stow) {
    case GrainStow.partlyFilled:
      return (factor: 1.12, why: 'partly filled');
    case GrainStow.inCoamingUntrimmed:
      return (factor: 1.12, why: 'A 10.4 condition (from 1 Jan 2026)');
    case GrainStow.filledTrimmed:
    case GrainStow.filledUntrimmed:
      if (h.centres == null) {
        throw GrainError('ask-centres', '${h.name}: say whether the booklet uses V centres (whole compartment) or C centres (allowing for the voids) for filled holds.');
      }
      return h.centres == GrainCentres.c ? (factor: 1.06, why: 'filled, C centres') : (factor: 1.00, why: 'filled, V centres');
    case GrainStow.secured:
    case GrainStow.empty:
      return (factor: 0, why: '');
  }
}

class GrainHoldLine {
  final GrainHold hold;
  final double weight; // cubic used / SF
  final double moment; // weight x VCG
  final double factor;
  final String factorWhy;
  final double uncorrectedHm; // VHM / SF
  final double grainHm; // uncorrected x factor
  const GrainHoldLine(this.hold, this.weight, this.moment, this.factor, this.factorWhy, this.uncorrectedHm, this.grainHm);
}

/// Weight, vertical moment and grain heeling moment of one hold.
///   weight = cubic used / SF;  moment = weight x VCG;
///   grain heeling moment = volumetric heeling moment / SF x factor.
/// [untrimmedEndsApproved]: the ship holds the untrimmed ends approval
/// (A 10.3 and/or A 10.4) needed for F-UT and IC-UT.
GrainHoldLine grainHoldLine(GrainHold h, {bool untrimmedEndsApproved = false}) {
  if (h.stow == GrainStow.empty) return GrainHoldLine(h, 0, 0, 0, 'empty hold', 0, 0);
  if (h.sf <= 0) throw GrainError('sf', '${h.name}: enter the stowage factor of the grain.');
  if (h.cubicUsed <= 0) throw GrainError('cubic', '${h.name}: enter the grain cubic used.');
  if (h.cubicFull > 0 && h.cubicUsed > h.cubicFull + 1e-6) {
    throw GrainError('cubic', '${h.name}: the cubic used is more than the hold\'s full grain cubic.');
  }
  if ((h.stow == GrainStow.filledUntrimmed || h.stow == GrainStow.inCoamingUntrimmed) && !untrimmedEndsApproved) {
    throw GrainError('approval', '${h.name}: untrimmed ends need the approval in the Document of Authorization (A 10.3 and/or A 10.4). The ship file has none.');
  }
  if (h.stow == GrainStow.inCoamingUntrimmed && !h.speciallySuitable) {
    throw GrainError('suitable', '${h.name}: the A 10.4 condition is only for a specially suitable hold.');
  }
  if (h.vhm == null) {
    throw GrainError(
        'no-figure',
        h.stow == GrainStow.inCoamingUntrimmed
            ? '${h.name}: the grain loading manual gives no heeling moment for the A 10.4 condition (manuals from before 2026 do not have it). TrimStab does not estimate it. Use another stowage, or the figure from an updated approved manual.'
            : '${h.name}: enter the volumetric heeling moment from the grain loading manual for this stowage. TrimStab does not estimate it.');
  }
  final f = grainFactor(h);
  final w = h.cubicUsed / h.sf;
  final unc = h.vhm! / (h.sfForMoment ?? h.sf);
  return GrainHoldLine(h, w, w * h.vcg, f.factor, f.why, unc, unc * f.factor);
}

/// Warnings on the stowage factors (they do not stop the calculation).
List<String> grainSfWarnings(List<GrainHold> holds, {double low = 1.10, double high = 2.00}) {
  final out = <String>[];
  for (final h in holds) {
    if (h.stow == GrainStow.empty || h.sf <= 0) continue;
    if (h.sf < low || h.sf > high) out.add('${h.name}: stowage factor ${h.sf} is unusual for grain. Check the figure and its unit.');
    if (h.sfForMoment != null && (h.sfForMoment! - h.sf).abs() > 1e-9) {
      out.add('${h.name}: the stowage factor for the heeling moment (${h.sfForMoment}) is not the one used for the weight (${h.sf}). '
          'A larger factor gives a smaller heeling moment: that is the unsafe side.');
    }
  }
  return out;
}

/// The booklet's table of maximum allowable grain heeling moments, entered with
/// displacement (or draft, whichever the booklet uses) and fluid KG.
class AllowableMomentTable {
  final List<double> rows; // displacement (or draft), rising
  final List<double> kgs; // KG, rising
  final List<List<double>> values; // [row][kg]
  AllowableMomentTable({required this.rows, required this.kgs, required this.values}) {
    if (rows.length < 2 || kgs.length < 2) throw const GrainError('table', 'The allowable moment table needs at least two rows and two KG columns.');
    if (values.length != rows.length || values.any((r) => r.length != kgs.length)) throw const GrainError('table', 'The allowable moment table has a row with the wrong number of figures.');
    for (var i = 1; i < rows.length; i++) {
      if (rows[i] <= rows[i - 1]) throw const GrainError('table', 'The allowable moment table: displacement (or draft) must rise from row to row.');
    }
    for (var i = 1; i < kgs.length; i++) {
      if (kgs[i] <= kgs[i - 1]) throw const GrainError('table', 'The allowable moment table: KG must rise from column to column.');
    }
  }

  /// Rows where the allowable moment does not fall as KG rises (a typing slip).
  List<String> get oddities => [
        for (var r = 0; r < rows.length; r++)
          for (var c = 1; c < kgs.length; c++)
            if (values[r][c] > values[r][c - 1]) 'Row ${rows[r]}: the allowable moment rises from KG ${kgs[c - 1]} to ${kgs[c]}. Check the figures.',
      ];

  /// Two-way linear interpolation. Outside the table: refused, never extended.
  ({double value, List<GrainStep> steps}) at(double row, double kg) {
    if (row < rows.first || row > rows.last || kg < kgs.first || kg > kgs.last) {
      throw GrainError(
          'outside',
          'Outside the booklet\'s allowable moment table (displacement ${rows.first} to ${rows.last}, KG ${kgs.first} to ${kgs.last}). '
          'TrimStab does not extend the table. Use the statical stability diagram (cross curves) method in the manual.');
    }
    int lower(List<double> a, double x) {
      var i = 0;
      while (i < a.length - 2 && x > a[i + 1]) {
        i++;
      }
      return i;
    }

    final r = lower(rows, row), c = lower(kgs, kg);
    final fk = (kg - kgs[c]) / (kgs[c + 1] - kgs[c]);
    final lo = values[r][c] + (values[r][c + 1] - values[r][c]) * fk;
    final hi = values[r + 1][c] + (values[r + 1][c + 1] - values[r + 1][c]) * fk;
    final fr = (row - rows[r]) / (rows[r + 1] - rows[r]);
    final v = lo + (hi - lo) * fr;
    String n(double x) => x == x.roundToDouble() ? x.toStringAsFixed(0) : x.toString();
    return (value: v, steps: [
      GrainStep('Allowable at ${n(rows[r])}, KG ${kg.toStringAsFixed(3)}', 'between KG ${n(kgs[c])} (${n(values[r][c])}) and KG ${n(kgs[c + 1])} (${n(values[r][c + 1])})', lo, ''),
      GrainStep('Allowable at ${n(rows[r + 1])}, KG ${kg.toStringAsFixed(3)}', 'between KG ${n(kgs[c])} (${n(values[r + 1][c])}) and KG ${n(kgs[c + 1])} (${n(values[r + 1][c + 1])})', hi, ''),
      GrainStep('Maximum allowable heeling moment', 'between the two rows, at ${row.toStringAsFixed(1)}', v, ''),
    ]);
  }
}

/// A weight in the condition that is not grain: lightship, constant, a tank.
class GrainWeight {
  final String name;
  final double weight, kg;
  final double fsm; // free surface moment of a slack tank, 0 otherwise
  const GrainWeight(this.name, this.weight, this.kg, {this.fsm = 0});
}

/// Straight-line reading of a booklet curve given as points (x rising).
/// Outside the points: refused.
double grainLinear(List<({double x, double y})> pts, double x, {String what = 'the table'}) {
  if (pts.length < 2 || x < pts.first.x || x > pts.last.x) throw GrainError('outside', 'Outside $what.');
  var i = 0;
  while (i < pts.length - 2 && x > pts[i + 1].x) {
    i++;
  }
  return pts[i].y + (pts[i + 1].y - pts[i].y) * (x - pts[i].x) / (pts[i + 1].x - pts[i].x);
}

class GrainCondition {
  final String name; // Departure, Intermediate, Arrival
  final List<GrainHoldLine> holds;
  final List<GrainWeight> weights;
  final double displacement, kgSolid, fsCorrection, verticalShiftCorrection, kgFluid, km, gm, requiredGm;
  final double totalHeelingMoment, allowableMoment, ratio;
  final double lambda0, lambda40; // heeling arms at 0 and 40 degrees (information)
  final double approxHeelDeg; // tan(heel) = moment / (displacement x GM): approximate
  final bool gmOk, momentOk;
  final List<GrainStep> steps; // the full working, in form order
  final List<String> warnings;
  const GrainCondition({
    required this.name, required this.holds, required this.weights, required this.displacement, required this.kgSolid,
    required this.fsCorrection, required this.verticalShiftCorrection, required this.kgFluid, required this.km, required this.gm,
    required this.requiredGm, required this.totalHeelingMoment, required this.allowableMoment, required this.ratio,
    required this.lambda0, required this.lambda40, required this.approxHeelDeg, required this.gmOk, required this.momentOk,
    required this.steps, required this.warnings,
  });
  bool get complies => gmOk && momentOk;
}

/// One condition of the voyage (departure, intermediate or arrival).
///
/// [km] is the KM from the ship's hydrostatics at this displacement.
/// [bookletMinimumGm]: the manual's own minimum GM if it gives one; the
/// required minimum is the greater of that and 0.30 m (Grain Code A 7.1.3).
/// [verticalShiftCorrection]: metres added to KG, only when the manual asks.
/// [tableUsesDisplacement]: false when the manual's table is entered with draft;
/// then give [tableRow] (the draft).
GrainCondition grainCondition({
  required String name,
  required List<GrainHold> holds,
  required List<GrainWeight> weights,
  required double km,
  required AllowableMomentTable allowable,
  double? bookletMinimumGm,
  double verticalShiftCorrection = 0,
  bool untrimmedEndsApproved = false,
  double? tableRow,
  String weightUnit = 'mt',
  String lengthUnit = 'm',
}) {
  final lines = [for (final h in holds) grainHoldLine(h, untrimmedEndsApproved: untrimmedEndsApproved)];
  final mu = '$weightUnit-$lengthUnit';
  final steps = <GrainStep>[];
  var cargo = 0.0, cargoMoment = 0.0, hm = 0.0;
  for (final l in lines.where((l) => l.hold.stow != GrainStow.empty)) {
    final h = l.hold;
    steps.addAll([
      GrainStep('${h.name} (${h.stow.code}) weight', 'cubic used ${h.cubicUsed} / SF ${h.sf}', l.weight, weightUnit),
      GrainStep('${h.name} vertical moment', 'weight x VCG ${h.vcg}', l.moment, mu),
    ]);
    cargo += l.weight;
    cargoMoment += l.moment;
  }
  steps.add(GrainStep('Total grain', 'sum of the holds', cargo, weightUnit));
  var disp = cargo, moment = cargoMoment, fsm = 0.0;
  for (final w in weights) {
    steps.add(GrainStep('${w.name} moment', 'weight ${w.weight} x KG ${w.kg}${w.fsm > 0 ? '; free surface moment ${w.fsm}' : ''}', w.weight * w.kg, mu));
    disp += w.weight;
    moment += w.weight * w.kg;
    fsm += w.fsm;
  }
  if (disp <= 0) throw const GrainError('empty', 'Enter the weights of the condition.');
  final kgSolid = moment / disp, fsc = fsm / disp, kgFluid = kgSolid + fsc + verticalShiftCorrection, gm = km - kgFluid;
  final req = m.max(0.30, bookletMinimumGm ?? 0.30);
  steps.addAll([
    GrainStep('Displacement', 'grain + all other weights', disp, weightUnit),
    GrainStep('Total vertical moment', 'sum of all moments', moment, mu),
    GrainStep('KG (solid)', 'total moment / displacement', kgSolid, lengthUnit, decimals: 3),
    GrainStep('Free surface correction', 'total free surface moment ${fsm.toStringAsFixed(0)} / displacement', fsc, lengthUnit, decimals: 3),
    if (verticalShiftCorrection != 0) GrainStep('Vertical shift correction', 'from the manual', verticalShiftCorrection, lengthUnit, decimals: 3),
    GrainStep('KG (fluid)', 'KG solid + corrections', kgFluid, lengthUnit, decimals: 3),
    GrainStep('KM', 'from the hydrostatic table at this displacement', km, lengthUnit, decimals: 3),
    GrainStep('GM', 'KM - KG fluid', gm, lengthUnit, decimals: 3),
    GrainStep('Required minimum GM', 'the greater of 0.30 and the manual\'s minimum', req, lengthUnit, decimals: 2),
  ]);
  for (final l in lines.where((l) => l.hold.stow != GrainStow.empty)) {
    final h = l.hold;
    steps.addAll([
      GrainStep('${h.name} heeling moment, uncorrected', 'volumetric heeling moment ${h.vhm} / SF ${h.sfForMoment ?? h.sf}', l.uncorrectedHm, mu),
      GrainStep('${h.name} grain heeling moment', 'x ${l.factor.toStringAsFixed(2)} (${l.factorWhy})', l.grainHm, mu),
    ]);
    hm += l.grainHm;
  }
  steps.add(GrainStep('Total grain heeling moment', 'sum of the holds', hm, mu));
  final a = allowable.at(tableRow ?? disp, kgFluid);
  steps.addAll(a.steps.map((s) => GrainStep(s.label, s.formula, s.value, mu)));
  final ratio = hm / a.value;
  final l0 = hm / disp;
  final heel = gm > 0 ? m.atan(hm / (disp * gm)) * 180 / m.pi : double.nan;
  steps.addAll([
    GrainStep('Actual / allowable', 'total grain heeling moment / maximum allowable', ratio, '', decimals: 3),
    GrainStep('Heeling arm at 0 degrees', 'total grain heeling moment / displacement', l0, lengthUnit, decimals: 4),
    GrainStep('Heeling arm at 40 degrees', '0.8 x heeling arm at 0 degrees', 0.8 * l0, lengthUnit, decimals: 4),
    GrainStep('Angle of heel, approximate', 'tan(heel) = heeling moment / (displacement x GM). Not the GZ method.', heel, 'deg', decimals: 2),
  ]);
  final warnings = [
    ...grainSfWarnings(holds),
    ...allowable.oddities,
    if (heel.isFinite && heel >= 10) 'The approximate heel is near 12 degrees. Use the statical stability diagram method in the manual.',
  ];
  return GrainCondition(
    name: name, holds: lines, weights: weights, displacement: disp, kgSolid: kgSolid, fsCorrection: fsc,
    verticalShiftCorrection: verticalShiftCorrection, kgFluid: kgFluid, km: km, gm: gm, requiredGm: req,
    totalHeelingMoment: hm, allowableMoment: a.value, ratio: ratio, lambda0: l0, lambda40: 0.8 * l0, approxHeelDeg: heel,
    gmOk: gm >= req, momentOk: hm <= a.value, steps: steps, warnings: warnings,
  );
}
