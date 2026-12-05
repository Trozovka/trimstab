// The two checks of 1.3 on the six readings: a reading that doesn't fit the
// others (whole metre misread, port and starboard swapped) and the expected
// drafts. Figures only; the screen is tested in draft_survey_test.dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:loadbook/survey_checks.dart';

FitFinding? fit(List<double> port, List<double> stbd, {double limit = 0.15}) => SurveyChecks.fit(
      port: {Station.fwd: port[0], Station.mid: port[1], Station.aft: port[2]},
      stbd: {Station.fwd: stbd[0], Station.mid: stbd[1], Station.aft: stbd[2]},
      // a 185 m ship: marks 5.27 m abaft FP, at midships, 8.6 m forward of AP
      xf: 5.27, xm: 92.5, xa: 176.4,
      limit: limit,
    );

void main() {
  test('a clean survey: no warning', () {
    expect(fit([4.75, 5.94, 7.14], [4.76, 5.97, 7.15]), isNull);
    // a listing ship with a normal sag of 6 cm is still clean
    expect(fit([4.65, 5.91, 7.05], [4.85, 6.11, 7.25]), isNull);
  });

  test('port and starboard swapped at one station: that station is named', () {
    // a ship listing 0.20 m to starboard; the aft pair was written the wrong way round
    final f = fit([4.65, 5.85, 7.25], [4.85, 6.05, 7.05])!;
    expect(f.station, Station.aft);
    expect(f.swapped, isTrue);
    final g = fit([4.85, 5.85, 7.05], [4.65, 6.05, 7.25])!;
    expect(g.station, Station.fwd);
    expect(g.swapped, isTrue);
    // a small list (4 cm): a swap changes nothing worth a warning
    expect(fit([4.73, 5.93, 7.17], [4.77, 5.97, 7.13]), isNull);
  });

  test('a whole metre misread on one mark: its station is named', () {
    final f = fit([4.75, 5.94, 7.14], [5.76, 5.97, 7.15])!; // 5.76 typed for 4.76
    expect(f.station, Station.fwd);
    expect(f.swapped, isFalse);
    expect(fit([4.75, 5.94, 7.14], [4.76, 4.97, 7.15])!.station, Station.mid);
    expect(fit([4.75, 5.94, 6.14], [4.76, 5.97, 7.15])!.station, Station.aft);
  });

  test('a whole metre misread on both marks of a station: a warning, but no station is blamed', () {
    final f = fit([5.75, 5.94, 7.14], [5.76, 5.97, 7.15])!;
    expect(f.station, isNull);
    expect(f.swapped, isFalse);
  });

  test('the limit can be changed', () {
    // 5.26 for 4.76: the midship mean is 0.12 m off the line
    expect(fit([4.75, 5.94, 7.14], [5.26, 5.97, 7.15]), isNull);
    expect(fit([4.75, 5.94, 7.14], [5.26, 5.97, 7.15], limit: 0.10)!.station, Station.fwd);
  });

  test('off the line: measured at the place of the midship marks', () {
    expect(SurveyChecks.offTheLine(fwd: 5, mid: 6, aft: 7, xf: 0, xm: 50, xa: 100), closeTo(0, 1e-12));
    expect(SurveyChecks.offTheLine(fwd: 5, mid: 6.1, aft: 7, xf: 0, xm: 50, xa: 100), closeTo(0.1, 1e-12));
    expect(SurveyChecks.offTheLine(fwd: 5, mid: 6, aft: 7, xf: 0, xm: 60, xa: 100), closeTo(-0.2, 1e-12));
  });

  test('expected drafts: silent when empty, a warning beyond the limit only', () {
    expect(SurveyChecks.farFrom(null, 8.85, 0.30), isFalse);
    expect(SurveyChecks.farFrom(8.85, 7.85, 0.30), isTrue); // 7.85 entered when the mark reads 8.85
    expect(SurveyChecks.farFrom(8.85, 8.60, 0.30), isFalse);
    expect(SurveyChecks.farFrom(8.85, 8.55, 0.30), isFalse); // exactly at the limit
    expect(SurveyChecks.farFrom(8.85, 8.54, 0.30), isTrue);
    expect(SurveyChecks.farFrom(8.85, 8.54, 0.50), isFalse);
  });
}
