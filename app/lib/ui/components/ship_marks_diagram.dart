import 'package:material_ui/material_ui.dart';

import '../theme/lb_theme.dart';
import '../theme/tokens.dart';

/// The six draft marks.
enum MarkPos { fwdPort, fwdStbd, midPort, midStbd, aftPort, aftStbd }

const markNames = {
  MarkPos.fwdPort: 'Forward, port',
  MarkPos.fwdStbd: 'Forward, starboard',
  MarkPos.midPort: 'Midship, port',
  MarkPos.midStbd: 'Midship, starboard',
  MarkPos.aftPort: 'Aft, port',
  MarkPos.aftStbd: 'Aft, starboard',
};

/// Short labels for the boxes on the ship figure.
const markShort = {
  MarkPos.fwdPort: 'Fwd P',
  MarkPos.fwdStbd: 'Fwd S',
  MarkPos.midPort: 'Mid P',
  MarkPos.midStbd: 'Mid S',
  MarkPos.aftPort: 'Aft P',
  MarkPos.aftStbd: 'Aft S',
};

/// The order of the boxes on the figure: forward to aft, port before
/// starboard. Tab, Next and Previous follow the walking order set by the
/// user; when none is set, they follow this order.
const markTabOrder = [
  MarkPos.fwdPort,
  MarkPos.fwdStbd,
  MarkPos.midPort,
  MarkPos.midStbd,
  MarkPos.aftPort,
  MarkPos.aftStbd,
];

/// What a box on the figure tells: nothing typed, typed, the one to read
/// next, a reading to check, or a reading that cannot be right.
enum MarkState { empty, done, next, warning, error }

/// The ship seen from above with the bow at the top: port boxes on the left,
/// starboard boxes on the right, forward, midship and aft from top to bottom.
/// The hull is drawn between the two columns, so each box sits beside its own
/// draft mark. [rowHeight] fixes the height of every row (phones); without it
/// a row is as high as its boxes need (Windows, where a box is the entry field).
class ShipGrid extends StatelessWidget {
  final Widget Function(BuildContext context, MarkPos mark) box;
  final double hullWidth;
  final double? rowHeight;
  final double gap;
  const ShipGrid({
    super.key,
    required this.box,
    this.hullWidth = 64,
    this.rowHeight,
    this.gap = 8,
  });

  /// Height of the line with PORT, Bow and STARBOARD above the boxes.
  static double headerHeight(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(12).clamp(12.0, 17.0) + 10;

  /// Whole height of the figure when [rowHeight] is given.
  static double fixedHeight(BuildContext context, double rowHeight) =>
      headerHeight(context) + 3 * rowHeight;

  @override
  Widget build(BuildContext context) {
    final c = context.lb.c;
    final tt = Theme.of(context).textTheme;
    final head = tt.labelSmall?.copyWith(
      color: c.textSecondary,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.8,
    );
    Widget title(String t) => Expanded(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(t, style: head, maxLines: 1),
      ),
    );
    Widget row(int i) {
      final line = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: gap / 2),
              child: box(context, markTabOrder[i * 2]),
            ),
          ),
          SizedBox(
            width: hullWidth,
            child: CustomPaint(
              painter: _HullPart(
                part: i,
                line: c.textSecondary,
                fill: Color.alphaBlend(
                  c.accent.withValues(alpha: 0.10),
                  c.surface,
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: gap / 2),
              child: box(context, markTabOrder[i * 2 + 1]),
            ),
          ),
        ],
      );
      return rowHeight != null
          ? SizedBox(height: rowHeight, child: line)
          : IntrinsicHeight(child: line);
    }

    return Semantics(
      container: true,
      label: 'Ship seen from above, bow at the top. Port on the left, starboard on the right.',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: headerHeight(context),
            child: ExcludeSemantics(
              child: Row(
                children: [
                  title('PORT'),
                  SizedBox(
                    width: hullWidth,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Bow', style: head, maxLines: 1),
                    ),
                  ),
                  title('STARBOARD'),
                ],
              ),
            ),
          ),
          for (var i = 0; i < 3; i++) row(i),
        ],
      ),
    );
  }
}

/// One third of the hull: 0 = bow (pointed), 1 = midship, 2 = stern. Each
/// part has a short line from the ship's side to the box beside it: the
/// draft mark.
class _HullPart extends CustomPainter {
  final int part;
  final Color line, fill;
  _HullPart({required this.part, required this.line, required this.fill});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final side = (w * 0.2).clamp(6.0, 14.0); // room between the hull and the boxes
    final l = side, r = w - side, cx = w / 2;
    final outline = Path(), body = Path();
    switch (part) {
      case 0:
        final top = (h * 0.08).clamp(2.0, 10.0);
        // a bow of a natural length, also when the row is high
        final shoulder = (top + (r - l) * 1.7).clamp(h * 0.3, h * 0.78);
        outline
          ..moveTo(l, h)
          ..lineTo(l, shoulder)
          ..quadraticBezierTo(l, top + (shoulder - top) * 0.35, cx, top)
          ..quadraticBezierTo(r, top + (shoulder - top) * 0.35, r, shoulder)
          ..lineTo(r, h);
        body.addPath(outline, Offset.zero);
        body.close();
      case 1:
        outline
          ..moveTo(l, 0)
          ..lineTo(l, h)
          ..moveTo(r, 0)
          ..lineTo(r, h);
        body.addRect(Rect.fromLTRB(l, 0, r, h));
      default:
        final bottom = h - (h * 0.08).clamp(2.0, 10.0), round = (r - l) * 0.28;
        outline
          ..moveTo(l, 0)
          ..lineTo(l, bottom - round)
          ..quadraticBezierTo(l, bottom, l + round, bottom)
          ..lineTo(r - round, bottom)
          ..quadraticBezierTo(r, bottom, r, bottom - round)
          ..lineTo(r, 0);
        body.addPath(outline, Offset.zero);
        body.close();
    }
    canvas.drawPath(body, Paint()..color = fill);
    final pen = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(outline, pen);
    // the draft marks: a short line each side, at the height of the boxes
    final y = h / 2;
    final mark = Paint()
      ..color = line
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(1, y), Offset(l + 3, y), mark);
    canvas.drawLine(Offset(r - 3, y), Offset(w - 1, y), mark);
  }

  @override
  bool shouldRepaint(_HullPart o) =>
      o.part != part || o.line != line || o.fill != fill;
}

/// A box on the ship figure for phones and for reading back: the short label,
/// the draft, and its state as a sign with a word (never by colour alone).
/// Tapping it opens that mark for entry.
class MarkCell extends StatelessWidget {
  final MarkPos mark;
  final String? value; // already formatted with its unit; null = nothing typed
  final String? detail; // second small line (reading back): "mean of 3"
  final MarkState state;
  final bool selected; // the mark open for entry now
  final bool large; // reading back
  final VoidCallback? onTap;
  const MarkCell({
    super.key,
    required this.mark,
    required this.value,
    required this.state,
    this.detail,
    this.selected = false,
    this.large = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.lb.c;
    final tt = Theme.of(context).textTheme;
    final (IconData? icon, String? word, Color edge) = switch (state) {
      MarkState.empty => (null, null, c.border),
      MarkState.done => (Icons.check, null, c.border),
      MarkState.next => (Icons.arrow_forward, 'Next', c.brass),
      MarkState.warning => (Icons.warning_amber_rounded, 'Check', c.warning),
      MarkState.error => (Icons.error_outline, 'Error', c.error),
    };
    final signColor = switch (state) {
      MarkState.done => c.success,
      MarkState.empty => c.textSecondary,
      _ => edge,
    };
    final strong = selected || state != MarkState.empty && state != MarkState.done;
    final valueStyle = lbNum(
      (large ? tt.headlineMedium : tt.headlineSmall)?.copyWith(
        fontWeight: FontWeight.w600,
        color: value == null ? c.textSecondary : c.text,
      ),
    );
    return Semantics(
      button: onTap != null,
      label:
          '${markNames[mark]}: ${value ?? 'not entered'}'
          '${word == null ? '' : ', $word'}${selected ? ', open' : ''}',
      child: ExcludeSemantics(
        child: Material(
          color: selected ? c.accent.withValues(alpha: 0.14) : c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Lb.radiusInput),
            side: BorderSide(
              color: selected ? c.accent : edge,
              width: strong ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: LayoutBuilder(
                builder: (context, box) {
                // A low box (short phone with the keypad up): less air, so the draft stays large.
                final low = box.maxHeight < 54;
                return Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: low ? 1 : 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            markShort[mark]!,
                            maxLines: 1,
                            style: (low ? tt.labelMedium : tt.labelLarge)?.copyWith(
                              color: c.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (icon != null) ...[
                            const SizedBox(width: 8),
                            Icon(icon, size: low ? 15 : 18, color: signColor),
                          ],
                          if (word != null) ...[
                            const SizedBox(width: 3),
                            Text(
                              word,
                              maxLines: 1,
                              style: (low ? tt.labelMedium : tt.labelLarge)?.copyWith(
                                color: signColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          value ?? '–',
                          maxLines: 1,
                          style: valueStyle,
                        ),
                      ),
                    ),
                    if (detail != null)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          detail!,
                          maxLines: 1,
                          style: tt.bodySmall?.copyWith(color: c.textSecondary),
                        ),
                      ),
                  ],
                ),
                );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
