// Grain stability, Phase 1. First test = the worked example in HQ's request
// (REQUEST-trimstab-grain-forms-2026-12-01.md, section 6): an invented
// Supramax, metric, V centres, booklet moments not corrected.
import 'package:core/core.dart';
import 'package:test/test.dart';

const sf = 1.30;
GrainHold hold(String n, GrainStow s, double full, double used, double vcg, double? vhm,
        {double? sfMoment, GrainCentres? centres = GrainCentres.v, bool? corrected = false, bool suitable = false}) =>
    GrainHold(name: n, stow: s, cubicFull: full, cubicUsed: used, vcg: vcg, vhm: vhm, sf: sf, sfForMoment: sfMoment, centres: centres, momentsAlreadyCorrected: corrected, speciallySuitable: suitable);

List<GrainHold> exampleHolds() => [
      hold('No.1', GrainStow.filledTrimmed, 8500, 8500, 9.80, 1100),
      hold('No.2', GrainStow.filledTrimmed, 11200, 11200, 9.60, 1450),
      hold('No.3', GrainStow.partlyFilled, 11200, 6500, 5.90, 4200),
      hold('No.4', GrainStow.filledTrimmed, 11200, 11200, 9.60, 1450),
      hold('No.5', GrainStow.filledUntrimmed, 10500, 10500, 9.70, 2600),
    ];

List<GrainWeight> others(double fo, double dOil, double fw) => [
      const GrainWeight('Lightship', 10500, 11.20),
      const GrainWeight('Constant', 300, 12.00),
      GrainWeight('Fuel oil', fo, 3.00, fsm: 1800),
      GrainWeight('Diesel oil', dOil, 6.00, fsm: 200),
      GrainWeight('Fresh water', fw, 13.00, fsm: 300),
    ];

final table = AllowableMomentTable(rows: [45000, 50000, 55000], kgs: [8.5, 9.0, 9.5, 10.0], values: [
  [24000, 21000, 18000, 15000],
  [25000, 21800, 18600, 15400],
  [25800, 22400, 19000, 15600],
]);
const kmCurve = [(x: 45000.0, y: 12.95), (x: 50000.0, y: 12.80), (x: 55000.0, y: 12.70)];

GrainCondition run(String name, double fo, double dOil, double fw, {List<GrainHold>? holds}) {
  final hs = holds ?? exampleHolds();
  final w = others(fo, dOil, fw);
  final disp = hs.fold(0.0, (a, h) => a + (h.stow == GrainStow.empty ? 0 : h.cubicUsed / h.sf)) + w.fold(0.0, (a, x) => a + x.weight);
  return grainCondition(name: name, holds: hs, weights: w, km: grainLinear(kmCurve, disp), allowable: table, untrimmedEndsApproved: true);
}

void main() {
  test('worked example, each hold: weight, moment, factor, grain heeling moment', () {
    final lines = [for (final h in exampleHolds()) grainHoldLine(h, untrimmedEndsApproved: true)];
    const want = [
      (6538.5, 64076.9, 1.00, 846.2),
      (8615.4, 82707.7, 1.00, 1115.4),
      (5000.0, 29500.0, 1.12, 3618.5),
      (8615.4, 82707.7, 1.00, 1115.4),
      (8076.9, 78346.2, 1.00, 2000.0),
    ];
    for (var i = 0; i < 5; i++) {
      expect(lines[i].weight, closeTo(want[i].$1, 0.05), reason: 'hold ${i + 1} weight');
      expect(lines[i].moment, closeTo(want[i].$2, 0.05), reason: 'hold ${i + 1} moment');
      expect(lines[i].factor, want[i].$3);
      expect(lines[i].grainHm, closeTo(want[i].$4, 0.05), reason: 'hold ${i + 1} heeling moment');
    }
    expect(lines.fold(0.0, (a, l) => a + l.weight), closeTo(36846.2, 0.05));
    expect(lines.fold(0.0, (a, l) => a + l.moment), closeTo(337338.5, 0.05));
    expect(lines.fold(0.0, (a, l) => a + l.grainHm), closeTo(8695.4, 0.05));
  });

  test('worked example, departure (FO 1,200 / DO 150 / FW 250)', () {
    final c = run('Departure', 1200, 150, 250);
    expect(c.displacement, closeTo(49246.2, 0.05));
    expect(c.kgSolid, closeTo(9.469, 0.0006));
    expect(c.fsCorrection, closeTo(0.047, 0.0006));
    expect(c.kgFluid, closeTo(9.515, 0.0006));
    expect(c.km, closeTo(12.823, 0.0006));
    expect(c.gm, closeTo(3.307, 0.0006));
    expect(c.requiredGm, 0.30);
    expect(c.totalHeelingMoment, closeTo(8695, 0.5));
    expect(c.allowableMoment, closeTo(18413, 0.5));
    expect(c.ratio, closeTo(0.472, 0.0006));
    expect(c.lambda0, closeTo(0.1766, 0.00006));
    expect(c.lambda40, closeTo(0.1413, 0.00006));
    expect(c.approxHeelDeg, closeTo(3.06, 0.006));
    expect(c.complies, isTrue);
  });

  test('worked example, arrival (FO 400 / DO 90 / FW 100): the worse condition', () {
    final c = run('Arrival', 400, 90, 100);
    expect(c.displacement, closeTo(48236.2, 0.05));
    expect(c.kgSolid, closeTo(9.569, 0.0006));
    expect(c.fsCorrection, closeTo(0.048, 0.0006));
    expect(c.kgFluid, closeTo(9.617, 0.0006));
    expect(c.km, closeTo(12.853, 0.0006));
    expect(c.gm, closeTo(3.236, 0.0006));
    expect(c.allowableMoment, closeTo(17657, 0.5));
    expect(c.ratio, closeTo(0.492, 0.0006));
    expect(c.lambda0, closeTo(0.1803, 0.00006));
    expect(c.lambda40, closeTo(0.1442, 0.00006));
    expect(c.approxHeelDeg, closeTo(3.19, 0.006));
    expect(c.complies, isTrue);
    expect(c.ratio, greaterThan(run('Departure', 1200, 150, 250).ratio));
  });

  test('the working lists every step in form order, each with its formula', () {
    final c = run('Departure', 1200, 150, 250);
    final labels = c.steps.map((s) => s.label).toList();
    int at(String l) => labels.indexOf(l);
    expect(at('No.1 (F-T) weight'), 0);
    expect(at('Total grain'), lessThan(at('Displacement')));
    expect(at('KG (solid)'), lessThan(at('Free surface correction')));
    expect(at('GM'), lessThan(at('No.1 heeling moment, uncorrected')));
    expect(at('Total grain heeling moment'), lessThan(at('Maximum allowable heeling moment')));
    expect(at('Maximum allowable heeling moment'), lessThan(at('Actual / allowable')));
    expect(c.steps.every((s) => s.formula.isNotEmpty && s.value != null), isTrue);
    expect(c.steps.firstWhere((s) => s.label == 'No.3 grain heeling moment').formula, 'x 1.12 (partly filled)');
  });

  test('(a) KG 10.2 m is outside the table: refused, never extended', () {
    expect(() => table.at(49246.2, 10.2), throwsA(isA<GrainError>().having((e) => e.code, 'code', 'outside')));
    expect(() => table.at(44999, 9.5), throwsA(isA<GrainError>()));
    expect(() => table.at(55001, 9.5), throwsA(isA<GrainError>()));
    expect(table.at(45000, 8.5).value, 24000); // the corners are inside
    expect(table.at(55000, 10.0).value, 15600);
  });

  test('(b) leaving hold 3 at factor 1.00 does not match the example', () {
    final wrong = exampleHolds()..[2] = hold('No.3', GrainStow.partlyFilled, 11200, 6500, 5.90, 4200, corrected: true);
    final c = run('Departure', 1200, 150, 250, holds: wrong);
    expect(c.holds[2].factor, 1.00);
    expect((c.totalHeelingMoment - 8695.4).abs(), greaterThan(300)); // 8,307.7, not 8,695.4
  });

  test('(c) SF 1.50 for the heeling moments with 1.30 for the weights: warned, and the moment is smaller', () {
    final hs = [for (final h in exampleHolds()) hold(h.name, h.stow, h.cubicFull, h.cubicUsed, h.vcg, h.vhm, sfMoment: 1.50)];
    final w = grainSfWarnings(hs);
    expect(w.length, 5);
    expect(w.first, contains('unsafe side'));
    expect(run('Departure', 1200, 150, 250, holds: hs).totalHeelingMoment, lessThan(8695));
    expect(grainSfWarnings(exampleHolds()), isEmpty);
    expect(grainSfWarnings([GrainHold(name: 'X', stow: GrainStow.filledTrimmed, sf: 0.9, cubicUsed: 1, vhm: 1)]).single, contains('unusual'));
  });

  test('factors: V 1.00, C 1.06, partly filled 1.12, A 10.4 1.12, already corrected 1.00', () {
    double f(GrainStow s, {GrainCentres? c = GrainCentres.v, bool? corrected = false}) => grainFactor(hold('H', s, 100, 100, 1, 10, centres: c, corrected: corrected, suitable: true)).factor;
    expect(f(GrainStow.filledTrimmed), 1.00);
    expect(f(GrainStow.filledUntrimmed, c: GrainCentres.c), 1.06);
    expect(f(GrainStow.partlyFilled), 1.12);
    expect(f(GrainStow.inCoamingUntrimmed), 1.12);
    expect(f(GrainStow.partlyFilled, corrected: true), 1.00);
    expect(f(GrainStow.filledTrimmed, c: GrainCentres.c, corrected: true), 1.00);
  });

  test('nothing is guessed: missing booklet facts stop the calculation with a plain question', () {
    String code(GrainHold h, {bool approved = true}) {
      try {
        grainHoldLine(h, untrimmedEndsApproved: approved);
        return 'ok';
      } on GrainError catch (e) {
        return e.code;
      }
    }

    expect(code(hold('H', GrainStow.filledTrimmed, 100, 100, 1, 10, corrected: null)), 'ask-corrected');
    expect(code(hold('H', GrainStow.filledTrimmed, 100, 100, 1, 10, centres: null)), 'ask-centres');
    expect(code(hold('H', GrainStow.partlyFilled, 100, 60, 1, null)), 'no-figure');
    expect(code(hold('H', GrainStow.partlyFilled, 100, 120, 1, 10)), 'cubic');
    expect(code(hold('H', GrainStow.filledUntrimmed, 100, 100, 1, 10), approved: false), 'approval');
    expect(code(hold('H', GrainStow.secured, 100, 60, 1, 10)), 'ask-secured');
  });

  test('A 10.4 (from 1 Jan 2026): only a specially suitable hold, only with the manual\'s own figure', () {
    GrainError? err(GrainHold h, {bool approved = true}) {
      try {
        grainHoldLine(h, untrimmedEndsApproved: approved);
        return null;
      } on GrainError catch (e) {
        return e;
      }
    }

    expect(err(hold('No.2', GrainStow.inCoamingUntrimmed, 100, 90, 1, 30, suitable: true), approved: false)!.code, 'approval');
    expect(err(hold('No.2', GrainStow.inCoamingUntrimmed, 100, 90, 1, 30))!.code, 'suitable');
    final none = err(hold('No.2', GrainStow.inCoamingUntrimmed, 100, 90, 1, null, suitable: true))!;
    expect(none.code, 'no-figure');
    expect(none.message, contains('does not estimate'));
    final ok = grainHoldLine(hold('No.2', GrainStow.inCoamingUntrimmed, 100, 90, 1, 30, suitable: true), untrimmedEndsApproved: true);
    expect(ok.grainHm, closeTo(30 / 1.30 * 1.12, 1e-9));
  });

  test('GM below the required minimum, or moment above allowable, does not comply', () {
    final w = others(1200, 150, 250);
    final lowGm = grainCondition(name: 'D', holds: exampleHolds(), weights: w, km: 9.70, allowable: table, untrimmedEndsApproved: true);
    expect(lowGm.gm, lessThan(0.30));
    expect(lowGm.gmOk, isFalse);
    expect(lowGm.complies, isFalse);
    final higherMin = grainCondition(name: 'D', holds: exampleHolds(), weights: w, km: 12.823, allowable: table, untrimmedEndsApproved: true, bookletMinimumGm: 3.5);
    expect(higherMin.requiredGm, 3.5);
    expect(higherMin.gmOk, isFalse);
    final small = AllowableMomentTable(rows: [45000, 55000], kgs: [8.5, 10.0], values: [[9000, 8000], [9000, 8000]]);
    final over = grainCondition(name: 'D', holds: exampleHolds(), weights: w, km: 12.823, allowable: small, untrimmedEndsApproved: true);
    expect(over.momentOk, isFalse);
    expect(over.ratio, greaterThan(1));
  });

  test('table checks: bad shape refused; a moment that rises with KG is pointed out', () {
    expect(() => AllowableMomentTable(rows: [1, 1], kgs: [1, 2], values: [[1, 1], [1, 1]]), throwsA(isA<GrainError>()));
    expect(() => AllowableMomentTable(rows: [1, 2], kgs: [1, 2], values: [[1, 1]]), throwsA(isA<GrainError>()));
    expect(AllowableMomentTable(rows: [1, 2], kgs: [8, 9], values: [[100, 120], [100, 90]]).oddities.length, 1);
    expect(table.oddities, isEmpty);
  });

  test('every screen line and the open questions are available to the app', () {
    expect(grainAidNote, contains('approved grain loading manual'));
    expect(grainToBeConfirmedByTheMaster.length, 6);
  });
}
