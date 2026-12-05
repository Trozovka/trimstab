import 'package:core/core.dart';
import 'package:test/test.dart';

void main() {
  UnitGroup g(String n) => unitGroups.firstWhere((x) => x.name == n);
  Unit u(UnitGroup gr, String s) => gr.units.firstWhere((x) => x.symbol == s);

  test('1 long ton = 1.016047 mt; 1000 mt = 984.207 LT', () {
    final w = g('Weight');
    expect(w.convert(1, u(w, 'LT'), u(w, 'mt')), closeTo(1.0160469, 1e-7));
    expect(w.convert(1000, u(w, 'mt'), u(w, 'LT')), closeTo(984.2065, 1e-4));
  });
  test('stowage factor: 1 m3/mt = 35.8813 ft3/LT (the cargo-book figure)', () {
    final s = g('Stowage factor');
    expect(s.convert(1, u(s, 'm3/mt'), u(s, 'ft3/LT')), closeTo(35.8813, 1e-4));
    expect(s.convert(48, u(s, 'ft3/LT'), u(s, 'm3/mt')), closeTo(1.33774, 1e-5));
  });
  test('length and temperature', () {
    final l = g('Length');
    expect(l.convert(10, u(l, 'm'), u(l, 'ft')), closeTo(32.8084, 1e-4));
    final t = g('Temperature');
    expect(t.convert(100, u(t, '°C'), u(t, '°F')), closeTo(212, 1e-9));
    expect(t.convert(32, u(t, '°F'), u(t, '°C')), closeTo(0, 1e-9));
    expect(t.convert(0, u(t, '°C'), u(t, 'K')), closeTo(273.15, 1e-9));
  });
  test('1 m3 = 6.28981 bbl', () {
    final v = g('Volume');
    expect(v.convert(1, u(v, 'm3'), u(v, 'bbl')), closeTo(6.28981, 1e-5));
  });
}
