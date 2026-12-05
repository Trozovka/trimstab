import 'package:core/core.dart';
import 'package:test/test.dart';

void main() {
  Ship sample(int holds) => Ship(
        name: 'MV Test',
        lbp: 185,
        lightship: 9042,
        marks: const DraftMarks(fwdAbaftFP: 5.27, midAbaftMidships: 0, aftForwardOfAP: 8.6),
        hydro: const [
          HydroRow(draft: 5, displacement: 24000, tpc: 51, mctc: 570, lcb: -5, lcf: 4, km: 18),
          HydroRow(draft: 6, displacement: 29100, tpc: 51.3, mctc: 578, lcb: -4.8, lcf: 3.7, km: 16.8),
        ],
        compartments: [
          for (var i = 1; i <= holds; i++)
            Compartment(id: 'h$i', name: 'No.$i C. Hold', kind: CompartmentKind.hold, capacity: 14000, lcg: -80 + i * 15.0, vcg: 10.2),
          const Compartment(id: 't1', name: 'FPT', kind: CompartmentKind.ballast, lcg: -85, vcg: 6, maxFsm: 1200),
        ],
      );

  test('any number of holds: 5, 7, 9', () {
    for (final n in [5, 7, 9]) {
      final s = sample(n);
      expect(s.holds.length, n);
      expect(s.tanks.length, 1);
    }
  });
  test('ship file round trip keeps everything', () {
    final s = sample(7);
    final back = Ship.fromFileText(s.toFileText());
    expect(back.toFileText(), s.toFileText());
    expect(back.holds[6].name, 'No.7 C. Hold');
  });
  test('rename keeps the id', () {
    final c = sample(5).holds.first.copyWith(name: 'Hold One');
    expect(c.id, 'h1');
    expect(c.name, 'Hold One');
  });
  test('missing data is listed in plain words', () {
    const blank = Ship(name: 'New ship');
    expect(blank.missingFor(Tool.draftSurvey), contains('Length between perpendiculars (Step 1)'));
    expect(sample(5).missingFor(Tool.draftSurvey), isEmpty);
    expect(sample(5).missingFor(Tool.grain), isNotEmpty);
  });
  test('wrong files are refused clearly', () {
    expect(() => Ship.fromFileText('{"hello":1}'), throwsFormatException);
    expect(() => Ship.fromFileText('{"loadbookShipFile":99,"name":"x"}'), throwsFormatException);
  });
}
