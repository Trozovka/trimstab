/// Hydrostatic table and interpolation.
///
/// Sign rule inside TrimStab: longitudinal positions (LCB, LCF, LCG) are
/// metres from midships, positive AFT, negative forward. Ship files whose
/// booklet uses the other rule are converted once when the table is entered.
library;

class HydroRow {
  final double draft; // m, in salt water 1.025
  final double displacement; // t, salt water
  final double tpc; // t/cm, salt water
  final double mctc; // t-m/cm, salt water
  final double lcb; // m from midships, + aft
  final double lcf; // m from midships, + aft
  final double km; // m above keel

  const HydroRow({
    required this.draft,
    required this.displacement,
    required this.tpc,
    required this.mctc,
    required this.lcb,
    required this.lcf,
    required this.km,
  });

  HydroRow _lerp(HydroRow b, double f) => HydroRow(
        draft: draft + (b.draft - draft) * f,
        displacement: displacement + (b.displacement - displacement) * f,
        tpc: tpc + (b.tpc - tpc) * f,
        mctc: mctc + (b.mctc - mctc) * f,
        lcb: lcb + (b.lcb - lcb) * f,
        lcf: lcf + (b.lcf - lcf) * f,
        km: km + (b.km - km) * f,
      );
}

class HydroRangeError implements Exception {
  final String message;
  HydroRangeError(this.message);
  @override
  String toString() => message;
}

/// A ship's hydrostatic table. Rows may have any spacing (0.5 m on joining,
/// 0.1 m later, finer if available); values between rows are interpolated
/// linearly, which is the method the booklets themselves intend.
class HydroTable {
  final List<HydroRow> rows;

  HydroTable(List<HydroRow> input)
      : rows = (List<HydroRow>.of(input)
          ..sort((a, b) => a.draft.compareTo(b.draft))) {
    if (rows.length < 2) {
      throw ArgumentError('Hydrostatic table needs at least 2 rows.');
    }
    for (var i = 1; i < rows.length; i++) {
      if (rows[i].draft == rows[i - 1].draft) {
        throw ArgumentError('Draft ${rows[i].draft} is entered twice.');
      }
      if (rows[i].displacement <= rows[i - 1].displacement) {
        throw ArgumentError(
            'Displacement must increase with draft (check row ${rows[i].draft} m).');
      }
    }
  }

  double get minDraft => rows.first.draft;
  double get maxDraft => rows.last.draft;

  /// Hydrostatic values at [draft] (salt water).
  HydroRow atDraft(double draft) {
    if (draft < minDraft - 1e-9 || draft > maxDraft + 1e-9) {
      throw HydroRangeError(
          'Draft ${draft.toStringAsFixed(3)} m is outside the table '
          '(${minDraft.toStringAsFixed(2)}-${maxDraft.toStringAsFixed(2)} m). '
          'Add more rows to the hydrostatic table.');
    }
    var lo = 0, hi = rows.length - 1;
    while (hi - lo > 1) {
      final mid = (lo + hi) >> 1;
      if (rows[mid].draft <= draft) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final a = rows[lo], b = rows[hi];
    final f = (draft - a.draft) / (b.draft - a.draft);
    return a._lerp(b, f.clamp(0.0, 1.0));
  }

  /// Draft (salt water) at which the table gives [displacement] tonnes.
  double draftForDisplacement(double displacement) {
    if (displacement < rows.first.displacement - 1e-9 ||
        displacement > rows.last.displacement + 1e-9) {
      throw HydroRangeError(
          'Displacement ${displacement.toStringAsFixed(0)} t is outside the table.');
    }
    var lo = 0, hi = rows.length - 1;
    while (hi - lo > 1) {
      final mid = (lo + hi) >> 1;
      if (rows[mid].displacement <= displacement) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final a = rows[lo], b = rows[hi];
    final f = (displacement - a.displacement) / (b.displacement - a.displacement);
    return a.draft + (b.draft - a.draft) * f;
  }

  /// Draft that gives the same displacement in water of [density] as
  /// [draft] gives... used to convert a draft limit stated in one water
  /// density into the equivalent salt-water draft (exact, from the table).
  double saltWaterEquivalent(double draft, double density) {
    final dispInWater = atDraft(draft).displacement * density / 1.025;
    return draftForDisplacement(dispInWater);
  }
}

/// Parse a CSV with header draft,disp,tpc,mctc,lcb,lcf,km.
HydroTable hydroFromCsv(String csv, {bool lcfLcbPositiveForward = false}) {
  final sign = lcfLcbPositiveForward ? -1.0 : 1.0;
  final rows = <HydroRow>[];
  for (final line in csv.split(RegExp(r'\r?\n')).skip(1)) {
    if (line.trim().isEmpty) continue;
    final v = line.split(',').map((s) => double.parse(s.trim())).toList();
    rows.add(HydroRow(
      draft: v[0],
      displacement: v[1],
      tpc: v[2],
      mctc: v[3],
      lcb: v[4] * sign,
      lcf: v[5] * sign,
      km: v[6],
    ));
  }
  return HydroTable(rows);
}

/// Sign check of a hydrostatic table. Volume builds up layer by layer at each
/// LCF, so LCB x displacement must equal the running sum of LCF x each slice of
/// displacement. A lost minus sign (common in spreadsheets) breaks this by
/// metres. Returns the worst mismatch (m) and the draft where it occurs.
({double mismatch, double atDraft}) lcbLcfConsistency(HydroTable t) {
  final r = t.rows;
  var moment = r.first.lcb * r.first.displacement;
  var worst = 0.0, at = r.first.draft;
  for (var i = 1; i < r.length; i++) {
    moment += (r[i].lcf + r[i - 1].lcf) / 2 * (r[i].displacement - r[i - 1].displacement);
    final e = (moment / r[i].displacement - r[i].lcb).abs();
    if (e > worst) {
      worst = e;
      at = r[i].draft;
    }
  }
  return (mismatch: worst, atDraft: at);
}
