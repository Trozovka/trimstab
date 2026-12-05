import 'package:material_ui/material_ui.dart';

import '../theme/lb_theme.dart';
import '../theme/tokens.dart';
import 'number_field.dart';
import 'status_chip.dart';

enum DraftUnit { metres, feetInches }

/// One reading. Metres box, or feet + inches boxes, depending on the unit.
class DraftReading {
  final metres = TextEditingController();
  final feet = TextEditingController();
  final inches = TextEditingController();
  void dispose() {
    metres.dispose();
    feet.dispose();
    inches.dispose();
  }

  double? valueIn(DraftUnit u) {
    if (u == DraftUnit.metres) return lbParse(metres.text);
    final f = lbParse(feet.text), i = lbParse(inches.text);
    if (f == null) return null;
    final inch = i ?? 0;
    if (inch < 0 || inch >= 12) return null;
    return (f * 12 + inch) * 0.0254; // feet and inches to metres
  }
}

/// The state of one draft mark: unit (per mark) and one or more readings.
/// Several readings = swell averaging; the mean is used.
class DraftMarkInput extends ChangeNotifier {
  DraftUnit unit;
  final List<DraftReading> readings = [DraftReading()];
  DraftMarkInput({this.unit = DraftUnit.metres}) {
    _listen(readings.first);
  }

  void _listen(DraftReading r) {
    r.metres.addListener(notifyListeners);
    r.feet.addListener(notifyListeners);
    r.inches.addListener(notifyListeners);
  }

  void setUnit(DraftUnit u) {
    if (u == unit) return;
    unit = u;
    notifyListeners();
  }

  void addReading() {
    final r = DraftReading();
    _listen(r);
    readings.add(r);
    notifyListeners();
  }

  void removeReading(int i) {
    if (readings.length <= 1) return;
    readings.removeAt(i).dispose();
    notifyListeners();
  }

  /// Mean of the filled readings, in metres. Null if none is filled or one is bad.
  double? get metres {
    final v = <double>[];
    for (final r in readings) {
      final x = r.valueIn(unit);
      final empty = unit == DraftUnit.metres
          ? r.metres.text.trim().isEmpty
          : r.feet.text.trim().isEmpty;
      if (empty) continue;
      if (x == null) return null;
      v.add(x);
    }
    return v.isEmpty ? null : v.reduce((a, b) => a + b) / v.length;
  }

  int get filled => readings.where((r) => r.valueIn(unit) != null).length;

  /// For autosave.
  Map<String, Object> toJson() => {
    'unit': unit.name,
    'readings': [
      for (final r in readings) [r.metres.text, r.feet.text, r.inches.text],
    ],
  };

  void loadJson(Map<String, dynamic> j) {
    unit = DraftUnit.values.asNameMap()[j['unit']] ?? DraftUnit.metres;
    final list = (j['readings'] as List?) ?? const [];
    while (readings.length < list.length) {
      addReading();
    }
    for (var i = 0; i < list.length; i++) {
      final x = (list[i] as List).cast<String>();
      readings[i].metres.text = x[0];
      readings[i].feet.text = x[1];
      readings[i].inches.text = x[2];
    }
    notifyListeners();
  }

  @override
  void dispose() {
    for (final r in readings) {
      r.dispose();
    }
    super.dispose();
  }
}

/// A draft mark entry: big value, unit toggle (m or ft-in, per mark),
/// optional extra readings for swell with the mean shown, inline status.
class DraftInputField extends StatelessWidget {
  final String label;
  final DraftMarkInput input;
  final LbStatus? status;
  final bool highlighted; // the mark being entered now
  final FocusNode? focusNode; // of the first reading, so a tap elsewhere can open it
  final bool dense; // a box on the ship figure (Windows): lower fields, less air
  const DraftInputField({
    super.key,
    required this.label,
    required this.input,
    this.status,
    this.highlighted = false,
    this.focusNode,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final lb = context.lb;
    final tt = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: input,
      builder: (context, _) {
        final ft = input.unit == DraftUnit.feetInches;
        final many = input.readings.length > 1;
        final mean = input.metres;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (highlighted) ...[
                  Icon(Icons.arrow_right, color: lb.c.brass, size: dense ? 24 : 28),
                  const SizedBox(width: 2),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: tt.titleMedium?.copyWith(
                      color: highlighted ? lb.c.text : lb.c.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                // Tab goes from draft to draft; the switch and the buttons are for the mouse or a tap.
                ExcludeFocusTraversal(
                  child: SegmentedButton<DraftUnit>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    minimumSize: dense ? const Size(48, 32) : const Size(56, 44),
                    tapTargetSize: dense ? MaterialTapTargetSize.shrinkWrap : MaterialTapTargetSize.padded,
                    visualDensity: VisualDensity.compact,
                  ),
                  segments: const [
                    ButtonSegment(
                      value: DraftUnit.metres,
                      label: Text('m'),
                      tooltip: 'Metric marks',
                    ),
                    ButtonSegment(
                      value: DraftUnit.feetInches,
                      label: Text('ft-in'),
                      tooltip: 'Imperial marks',
                    ),
                  ],
                  selected: {input.unit},
                  onSelectionChanged: (v) => input.setUnit(v.first),
                ),
                ),
              ],
            ),
            SizedBox(height: dense ? 2 : Lb.s1),
            for (var i = 0; i < input.readings.length; i++)
              Padding(
                padding: EdgeInsets.only(bottom: dense ? 2 : Lb.s1),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ft
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: NumberField(
                                    label: many
                                        ? 'Reading ${i + 1}, feet'
                                        : 'Feet',
                                    unit: 'ft',
                                    controller: input.readings[i].feet,
                                    focusNode: i == 0 ? focusNode : null,
                                    compact: dense,
                                    inBox: dense,
                                  ),
                                ),
                                const SizedBox(width: Lb.s1),
                                Expanded(
                                  child: NumberField(
                                    label: 'Inches',
                                    unit: 'in',
                                    controller: input.readings[i].inches,
                                    required: false,
                                    compact: dense,
                                    inBox: dense,
                                  ),
                                ),
                              ],
                            )
                          : NumberField(
                              label: many ? 'Reading ${i + 1}' : 'Draft',
                              unit: 'm',
                              controller: input.readings[i].metres,
                              focusNode: i == 0 ? focusNode : null,
                              compact: dense,
                                    inBox: dense,
                            ),
                    ),
                    if (many)
                      Padding(
                        padding: EdgeInsets.only(top: dense ? 0 : 28),
                        child: ExcludeFocusTraversal(
                          child: IconButton(
                            tooltip: 'Remove this reading',
                            onPressed: () => input.removeReading(i),
                            icon: const Icon(Icons.close),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            // Wraps onto two lines at large text sizes instead of overflowing.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Lb.s2,
              children: [
                ExcludeFocusTraversal(
                  child: TextButton.icon(
                    style: dense
                        ? TextButton.styleFrom(
                            minimumSize: const Size(0, 32),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            visualDensity: VisualDensity.compact,
                          )
                        : null,
                    onPressed: input.addReading,
                    icon: const Icon(Icons.add),
                    label: Text(many ? 'Add reading' : 'Swell? Add reading'),
                  ),
                ),
                if ((many || ft) && (mean != null || many))
                  Text(
                    mean == null
                        ? 'Mean: fill the readings'
                        : '${many ? 'Mean of ${input.filled}: ' : '= '}${mean.toStringAsFixed(3)} m',
                    style: lbNum(tt.titleMedium),
                  ),
              ],
            ),
            if (status != null) ...[
              const SizedBox(height: 4),
              StatusChip(status!),
            ],
          ],
        );
      },
    );
  }
}
