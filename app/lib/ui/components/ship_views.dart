import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/lb_theme.dart';
import '../theme/tokens.dart';

/// What the two checking pictures need. All figures come from the survey
/// as it stands: nothing is worked out here except the list angle.
class ShipShape {
  final double fwd, mid, aft; // drafts at the perpendiculars, m
  final double trim; // m, + by the stern
  final double hogSag; // m, + sagging
  final double midPort, midStbd; // midship readings, m
  final double? breadth; // m, from the ship data; null = not entered
  const ShipShape({
    required this.fwd,
    required this.mid,
    required this.aft,
    required this.trim,
    required this.hogSag,
    required this.midPort,
    required this.midStbd,
    this.breadth,
  });

  /// Starboard deeper than port at midships, m (+ = list to starboard).
  double get sideDifference => midStbd - midPort;

  /// List in degrees (+ to starboard), only when the breadth is known.
  double? get listDegrees => breadth == null || breadth! <= 0
      ? null
      : math.atan(sideDifference / breadth!) * 180 / math.pi;

  /// Under half a centimetre the ship is shown and called upright / even.
  static const small = 0.005;

  String get trimText => trim.abs() < small
      ? 'Even keel'
      : 'Trim ${trim.abs().toStringAsFixed(3)} m by the ${trim > 0 ? 'stern' : 'head'}';

  String get hogSagText => hogSag.abs() < small / 5
      ? 'No hog or sag'
      : '${hogSag > 0 ? 'Sag' : 'Hog'} ${(hogSag.abs() * 100).toStringAsFixed(1)} cm';

  String get sideText => sideDifference.abs() < small
      ? 'Midship port and starboard read the same'
      : 'Midship ${sideDifference > 0 ? 'starboard' : 'port'} is ${sideDifference.abs().toStringAsFixed(2)} m deeper';

  String? get listText {
    final d = listDegrees;
    if (d == null) return null;
    if (sideDifference.abs() < small) return 'Upright';
    return 'List ${d.abs().toStringAsFixed(2)}° to ${d > 0 ? 'starboard' : 'port'}';
  }

  static const breadthLine =
      "Enter the ship's breadth in ship data to see list in degrees.";
  static const note = 'Exaggerated for checking. Not to scale.';
}

/// The ship from the side (trim, hog or sag) and from astern (list), drawn
/// from the six readings so a wrong figure shows as a wrong shape.
/// Side by side when there is room, else one under the other.
class ShipViews extends StatelessWidget {
  final ShipShape shape;
  const ShipViews({super.key, required this.shape});

  @override
  Widget build(BuildContext context) {
    final c = context.lb.c;
    final tt = Theme.of(context).textTheme;
    final head = tt.labelMedium?.copyWith(
      color: c.textSecondary,
      fontWeight: FontWeight.w700,
    );
    final strong = lbNum(tt.titleMedium?.copyWith(fontWeight: FontWeight.w600));
    final plain = lbNum(tt.bodyMedium);
    final small = lbNum(tt.bodySmall?.copyWith(color: c.textSecondary));

    Widget station(String name, double v) => Text(
      '$name ${v.toStringAsFixed(Lb.calcDraftDecimals)} m',
      maxLines: 1,
      style: small,
    );

    final side = Semantics(
      container: true,
      label:
          'Side view. ${shape.trimText}. ${shape.hogSagText}. ${ShipShape.note}',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('SIDE VIEW', style: head),
            const SizedBox(height: 4),
            SizedBox(
              height: 96,
              child: CustomPaint(
                painter: _SidePainter(
                  trim: shape.trim,
                  hogSag: shape.hogSag,
                  line: c.textSecondary,
                  water: c.accent,
                  hull: Color.alphaBlend(c.accent.withValues(alpha: 0.10), c.surface),
                  wet: Color.alphaBlend(c.accent.withValues(alpha: 0.30), c.surface),
                ),
              ),
            ),
            const SizedBox(height: 2),
            // the three drafts under their places; made smaller rather than cut where the room is short
            LayoutBuilder(
              builder: (context, box) => FittedBox(
                fit: BoxFit.scaleDown,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: box.maxWidth),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      station('Aft', shape.aft),
                      const SizedBox(width: 10),
                      station('Mid', shape.mid),
                      const SizedBox(width: 10),
                      station('Fwd', shape.fwd),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(shape.trimText, style: strong),
            Text(shape.hogSagText, style: plain),
          ],
        ),
      ),
    );

    final list = shape.listText;
    final end = Semantics(
      container: true,
      label:
          'End view, seen from astern. ${list ?? ''} ${shape.sideText}. '
          '${list == null ? ShipShape.breadthLine : ''} ${ShipShape.note}',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('END VIEW, FROM ASTERN', style: head),
            const SizedBox(height: 4),
            SizedBox(
              height: 96,
              child: CustomPaint(
                painter: _EndPainter(
                  difference: shape.sideDifference,
                  line: c.textSecondary,
                  water: c.accent,
                  hull: Color.alphaBlend(c.accent.withValues(alpha: 0.10), c.surface),
                  wet: Color.alphaBlend(c.accent.withValues(alpha: 0.30), c.surface),
                  label: small,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Port ${shape.midPort.toStringAsFixed(Lb.observedDraftDecimals)} m   '
              'Stbd ${shape.midStbd.toStringAsFixed(Lb.observedDraftDecimals)} m',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: small,
            ),
            const SizedBox(height: 6),
            if (list != null) Text(list, style: strong),
            Text(shape.sideText, style: list == null ? strong : plain),
            if (list == null) Text(ShipShape.breadthLine, style: plain),
          ],
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 520;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: side),
                  const SizedBox(width: Lb.s3),
                  Expanded(flex: 2, child: end),
                ],
              )
            else ...[
              side,
              const SizedBox(height: Lb.s2),
              end,
            ],
            const SizedBox(height: Lb.s1),
            Text(ShipShape.note, style: tt.bodySmall?.copyWith(color: c.textSecondary)),
          ],
        );
      },
    );
  }
}

/// The ship from the side, stern on the left, bow on the right, floating on
/// a level waterline. Trim and bend are drawn larger than life, each on its
/// own scale, so a few centimetres still show.
class _SidePainter extends CustomPainter {
  final double trim, hogSag;
  final Color line, water, hull, wet;
  _SidePainter({
    required this.trim,
    required this.hogSag,
    required this.line,
    required this.water,
    required this.hull,
    required this.wet,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final wl = h * 0.52; // the waterline
    const meanDepth = 26.0, freeboard = 20.0;
    final xa = w * 0.07, xf = w * 0.90, xm = (xa + xf) / 2;
    // Trim: 30 px a metre, at least 4 px once it is real, at most 14 px.
    final t = trim.abs() < ShipShape.small
        ? 0.0
        : trim.sign * (trim.abs() * 30).clamp(4.0, 14.0);
    // Bend: 1.2 px a centimetre, at least 3 px once it is real, at most 9 px.
    final b = hogSag.abs() < ShipShape.small / 5
        ? 0.0
        : hogSag.sign * (hogSag.abs() * 120).clamp(3.0, 9.0);
    final ya = wl + meanDepth + t / 2, yf = wl + meanDepth - t / 2;
    final ym = wl + meanDepth + b;
    // a curve through aft, midship and forward
    final cy = 2 * ym - (ya + yf) / 2;
    final depth = meanDepth + freeboard;
    final rake = w * 0.045; // the bow leans forward
    final body = Path()
      ..moveTo(xa, ya - depth)
      ..lineTo(xa, ya - 5)
      ..quadraticBezierTo(xa, ya, xa + 6, ya + (cy - ya) * 12 / (xf - xa))
      ..quadraticBezierTo(xm, cy, xf, yf)
      ..lineTo(xf + rake, yf - depth)
      ..quadraticBezierTo(xm, cy - depth, xa, ya - depth)
      ..close();
    // the house aft, so the stern is known at a glance
    final houseW = (w * 0.09).clamp(16.0, 34.0);
    final house = Path()
      ..addRect(Rect.fromLTWH(xa + w * 0.03, ya - depth - 13 + (cy - ya) * 0.12, houseW, 14));
    canvas.drawPath(house, Paint()..color = hull);
    canvas.drawPath(body, Paint()..color = hull);
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, wl, w, h));
    canvas.drawPath(body, Paint()..color = wet);
    canvas.restore();
    final pen = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(house, pen);
    canvas.drawPath(body, pen);
    canvas.drawLine(
      Offset(0, wl),
      Offset(w, wl),
      Paint()
        ..color = water
        ..strokeWidth = 2,
    );
    // the three draft stations
    final mark = Paint()
      ..color = line
      ..strokeWidth = 1.2;
    for (final (x, y) in [(xm, ym)]) {
      canvas.drawLine(Offset(x, wl), Offset(x, y), mark);
    }
  }

  @override
  bool shouldRepaint(_SidePainter o) =>
      o.trim != trim || o.hogSag != hogSag || o.line != line || o.water != water || o.hull != hull || o.wet != wet;
}

/// The midship section seen from astern: port on the left, starboard on the
/// right, as on the ship figure. Tilted to the deeper side, larger than life.
class _EndPainter extends CustomPainter {
  final double difference; // starboard deeper than port, m
  final Color line, water, hull, wet;
  final TextStyle label;
  _EndPainter({
    required this.difference,
    required this.line,
    required this.water,
    required this.hull,
    required this.wet,
    required this.label,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final wl = h * 0.52;
    // 40 degrees a metre of difference, at least 3 once it is real, at most 12.
    final deg = difference.abs() < ShipShape.small
        ? 0.0
        : difference.sign * (difference.abs() * 40).clamp(3.0, 12.0);
    final bw = math.min(w * 0.5, 110.0), above = 24.0, below = 28.0;
    final section = Path()
      ..addRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(-bw / 2, -above, bw / 2, below),
          bottomLeft: const Radius.circular(9),
          bottomRight: const Radius.circular(9),
        ),
      );
    final turned = section.transform(
      (Matrix4.translationValues(w / 2, wl, 0)..rotateZ(deg * math.pi / 180)).storage,
    );
    canvas.drawPath(turned, Paint()..color = hull);
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, wl, w, h));
    canvas.drawPath(turned, Paint()..color = wet);
    canvas.restore();
    canvas.drawPath(
      turned,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawLine(
      Offset(0, wl),
      Offset(w, wl),
      Paint()
        ..color = water
        ..strokeWidth = 2,
    );
    // the ship's own upright line, so the tilt can be seen
    canvas.save();
    canvas.translate(w / 2, wl);
    canvas.rotate(deg * math.pi / 180);
    canvas.drawLine(
      Offset(0, -above - 8),
      Offset(0, below),
      Paint()
        ..color = line
        ..strokeWidth = 1,
    );
    canvas.restore();
    for (final (text, x) in [('P', w / 2 - bw / 2 - 16), ('S', w / 2 + bw / 2 + 8)]) {
      final tp = TextPainter(
        text: TextSpan(text: text, style: label.copyWith(fontWeight: FontWeight.w700)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x, wl - above - 6));
    }
  }

  @override
  bool shouldRepaint(_EndPainter o) =>
      o.difference != difference || o.line != line || o.water != water || o.hull != hull || o.wet != wet || o.label != label;
}
