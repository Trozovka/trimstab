// Draws the TrimStab icon (1024 px) into test/goldens/icon_1024.png.
// Run with --update-goldens to regenerate, then tool/make_icons.py.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class LoadbookIcon extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final w = s.width;
    final r = RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(w * 0.2));
    c.drawRRect(r, Paint()..color = const Color(0xFF00695C));
    // hull (side view, bow to the right)
    final hull = Path()
      ..moveTo(w * 0.14, w * 0.47)
      ..lineTo(w * 0.80, w * 0.47)
      ..quadraticBezierTo(w * 0.90, w * 0.47, w * 0.88, w * 0.56)
      ..lineTo(w * 0.80, w * 0.73)
      ..lineTo(w * 0.22, w * 0.73)
      ..quadraticBezierTo(w * 0.15, w * 0.73, w * 0.14, w * 0.64)
      ..close();
    c.drawPath(hull, Paint()..color = Colors.white);
    // accommodation aft
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.17, w * 0.30, w * 0.13, w * 0.17), Radius.circular(w * 0.015)),
        Paint()..color = Colors.white);
    // hatch covers
    for (var i = 0; i < 4; i++) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * (0.36 + i * 0.105), w * 0.41, w * 0.08, w * 0.06), Radius.circular(w * 0.01)),
          Paint()..color = Colors.white);
    }
    // brass waterline
    c.drawRect(Rect.fromLTWH(w * 0.06, w * 0.61, w * 0.88, w * 0.025), Paint()..color = const Color(0xFFD4A649));
    // draft mark ticks at the bow
    for (var i = 0; i < 3; i++) {
      c.drawRect(Rect.fromLTWH(w * 0.74, w * (0.50 + i * 0.075), w * 0.06, w * 0.018), Paint()..color = const Color(0xFF00695C));
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

void main() {
  for (final size in [16, 24, 32, 48, 64, 72, 96, 128, 144, 192, 256, 512, 1024]) {
    testWidgets('icon $size', (tester) async {
      tester.view.physicalSize = Size(size.toDouble(), size.toDouble());
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: RepaintBoundary(child: SizedBox(width: size.toDouble(), height: size.toDouble(), child: CustomPaint(painter: LoadbookIcon())))),
      ));
      await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('goldens/icon_$size.png'));
    });
  }
}
