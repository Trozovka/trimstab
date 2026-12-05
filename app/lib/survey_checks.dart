// Draft survey: two checks on the readings as typed. They only read the six
// readings; no figure of the survey is worked out or changed here.

enum Station { fwd, mid, aft }

const stationNames = {
  Station.fwd: 'forward',
  Station.mid: 'midship',
  Station.aft: 'aft',
};

/// What the "doesn't fit" check found.
class FitFinding {
  /// The station that does not fit, when the readings show which one it is.
  /// Null = the three stations are not on one line, but any of them could
  /// be the wrong one.
  final Station? station;

  /// Port and starboard look swapped at [station].
  final bool swapped;
  const FitFinding(this.station, {this.swapped = false});
}

class SurveyChecks {
  static const defaultExpectedLimit = 0.30; // m
  static const defaultFitLimit = 0.15; // m

  static const farFromExpected =
      'Far from expected draft. Check for a misread mark.';
  static const doesNotFit =
      "This mark doesn't fit the other readings. Read it again.";
  static const maybeSwapped = '$doesNotFit Port and starboard may be swapped.';
  static const oneStationOff =
      "One station doesn't fit the other two. Read the marks again.";

  /// True when the mean of a station is further from the expected draft
  /// than [limit]. No expected draft = silent.
  static bool farFrom(double? expected, double mean, double limit) =>
      expected != null && (mean - expected).abs() > limit + 1e-9;

  /// How far the midship mean is from the straight line through the forward
  /// and aft means, at the place of the midship marks (m, + = deeper).
  /// [xf], [xm], [xa] = the marks' distances from the forward perpendicular.
  static double offTheLine({
    required double fwd,
    required double mid,
    required double aft,
    required double xf,
    required double xm,
    required double xa,
  }) => mid - (fwd + (aft - fwd) * (xm - xf) / (xa - xf));

  /// The reading that does not fit. [port] and [stbd] hold the reading of
  /// each station. With three stations a bend alone cannot tell which one is
  /// wrong, so the station is named only when its own port and starboard
  /// readings give it away (they differ by more than [sideLimit], and more
  /// than at the other stations).
  static FitFinding? fit({
    required Map<Station, double> port,
    required Map<Station, double> stbd,
    required double xf,
    required double xm,
    required double xa,
    double limit = defaultFitLimit,
    double sideLimit = 0.10,
  }) {
    double mean(Station s) => (port[s]! + stbd[s]!) / 2;
    double side(Station s) => stbd[s]! - port[s]!;
    final off = offTheLine(
      fwd: mean(Station.fwd),
      mid: mean(Station.mid),
      aft: mean(Station.aft),
      xf: xf,
      xm: xm,
      xa: xa,
    );
    if (off.abs() > limit + 1e-9) {
      final by = [...Station.values]
        ..sort((a, b) => side(b).abs().compareTo(side(a).abs()));
      final worst = side(by[0]).abs(), second = side(by[1]).abs();
      return FitFinding(
        worst > sideLimit + 1e-9 && worst - second > sideLimit ? by[0] : null,
      );
    }
    // On one line. A swap of port and starboard leaves the mean as it was:
    // it shows as one station leaning the other way from the other two.
    for (final s in Station.values) {
      final o = Station.values.where((x) => x != s).toList();
      final a = side(o[0]), b = side(o[1]), mine = side(s);
      if (a * b > 0 && mine * a < 0 && (mine - (a + b) / 2).abs() > limit + 1e-9) {
        return FitFinding(s, swapped: true);
      }
    }
    return null;
  }
}
