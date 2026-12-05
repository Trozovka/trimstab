// Checks every text/background pair of every palette against the limits in
// the design brief. Fails the build if a colour change makes text unreadable.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:loadbook/ui/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

double _lum(Color c) {
  double ch(double v) => v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double contrast(Color a, Color b) {
  final x = _lum(a), y = _lum(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  for (final p in LbPalette.values) {
    final c = lbColorsFor(p);
    group(p.name, () {
      void need(String what, Color fg, Color bg, double min) => test('$what >= $min', () {
            final r = contrast(fg, bg);
            expect(r, greaterThanOrEqualTo(min), reason: '$what is ${r.toStringAsFixed(2)}:1');
          });
      for (final (bgName, bg) in [('background', c.background), ('surface', c.surface)]) {
        need('text on $bgName', c.text, bg, 7); // body text, WCAG AAA
        need('secondary text on $bgName', c.textSecondary, bg, 4.5);
        need('accent on $bgName', c.accent, bg, 4.5); // links, icons, outlined buttons
        need('success on $bgName', c.success, bg, 4.5);
        need('warning on $bgName', c.warning, bg, 4.5);
        need('error on $bgName', c.error, bg, 4.5);
        need('disabled on $bgName', c.disabled, bg, 3);
        need('brass focus ring on $bgName', c.brass, bg, 3); // non-text, WCAG 1.4.11
      }
      need('button label on accent', c.onAccent, c.accent, 4.5); // 16 sp+ semibold labels
      need('app bar title on bar', c.onBar, c.bar, 4.5); // 18 sp+ semibold = large text
      need('label on filled button', c.onFill, c.fill, 4.5);

      if (p == LbPalette.night) {
        test('night: nothing brighter than the main text', () {
          final limit = _lum(c.text) + 1e-9;
          for (final x in [c.textSecondary, c.disabled, c.accent, c.onBar, c.brass, c.success, c.warning, c.error, c.border, c.fill, c.onFill]) {
            expect(_lum(x), lessThanOrEqualTo(limit), reason: '0x${x.toARGB32().toRadixString(16)} is too bright');
          }
        });
      }
    });
  }
}
