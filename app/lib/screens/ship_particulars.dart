import 'package:core/core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../store.dart';
import '../ui/components/components.dart';
import '../ui/theme/lb_theme.dart';
import '../widgets.dart';

/// Step 1: main details and draft marks.
class ShipParticularsScreen extends StatefulWidget {
  final ShipStore store;
  final Ship? ship;
  const ShipParticularsScreen({super.key, required this.store, this.ship});
  @override
  State<ShipParticularsScreen> createState() => _ShipParticularsScreenState();
}

class _ShipParticularsScreenState extends State<ShipParticularsScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController name, imo, lbp, beam, lightship, lightshipKg, fwd, mid, aft;
  bool positiveForward = false;

  String _f(double? v) => v == null ? '' : v.toString();

  @override
  void initState() {
    super.initState();
    final s = widget.ship;
    name = TextEditingController(text: s?.name ?? '');
    imo = TextEditingController(text: s?.imo ?? '');
    lbp = TextEditingController(text: _f(s?.lbp));
    lightship = TextEditingController(text: _f(s?.lightship));
    beam = TextEditingController(text: _f(s?.beam));
    lightshipKg = TextEditingController(text: _f(s?.lightshipKg));
    fwd = TextEditingController(text: _f(s?.marks?.fwdAbaftFP));
    mid = TextEditingController(text: _f(s?.marks?.midAbaftMidships));
    aft = TextEditingController(text: _f(s?.marks?.aftForwardOfAP));
    positiveForward = s?.bookletPositiveForward ?? false;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) {
      toast(context, 'Please check the boxes marked in red.');
      return;
    }
    final base = widget.ship ?? Ship(name: name.text.trim());
    final updated = base.copyWith(
      name: name.text.trim(),
      imo: imo.text.trim().isEmpty ? null : imo.text.trim(),
      lbp: numOf(lbp),
      lightship: numOf(lightship),
      beam: lbParse(beam.text),
      lightshipKg: lbParse(lightshipKg.text),
      marks: DraftMarks(
        fwdAbaftFP: numOf(fwd),
        midAbaftMidships: numOf(mid),
        aftForwardOfAP: numOf(aft),
      ),
      bookletPositiveForward: positiveForward,
    );
    await widget.store.save(updated, replacing: widget.ship);
    if (!mounted) return;
    toast(context, 'Ship details saved.');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final lb = context.lb;
    Widget textBox(
      String label,
      TextEditingController c, {
      String? Function(String?)? validator,
      TextInputType? type,
      List<TextInputFormatter>? fmt,
    }) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: tt.labelMedium?.copyWith(color: lb.c.textSecondary),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: c,
            validator: validator,
            keyboardType: type,
            inputFormatters: fmt,
            style: tt.titleMedium,
          ),
        ],
      ),
    );
    final main = SectionCard(
      title: 'Main details',
      children: [
        textBox(
          'Ship name',
          name,
          validator: (v) => (v == null || v.trim().isEmpty)
              ? 'Please enter the ship name'
              : null,
        ),
        textBox(
          'IMO number (optional)',
          imo,
          type: TextInputType.number,
          fmt: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(7),
          ],
          validator: (v) => (v == null || v.isEmpty || v.length == 7)
              ? null
              : 'IMO numbers have 7 digits',
        ),
        NumField(
          'Length between perpendiculars',
          'm',
          lbp,
          hint: 'From the booklet, e.g. 185.00',
        ),
        NumField('Lightship', 'mt', lightship),
      ],
    );
    final marks = SectionCard(
      title: 'Draft marks',
      children: [
        NumField(
          'Forward marks abaft FP',
          'm',
          fwd,
          allowNegative: true,
          hint: 'Minus if the marks are forward of FP',
        ),
        NumField(
          'Midship marks abaft midships',
          'm',
          mid,
          allowNegative: true,
          hint: '0 if the marks are at midships',
        ),
        NumField(
          'Aft marks forward of AP',
          'm',
          aft,
          allowNegative: true,
          hint: 'Minus if the marks are abaft AP',
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('My booklet measures LCG / LCF plus = forward'),
          subtitle: const Text(
            'TrimStab works plus = aft and converts for you',
          ),
          value: positiveForward,
          onChanged: (v) => setState(() => positiveForward = v ?? false),
        ),
      ],
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): _save,
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Step 1: Main details')),
        body: Form(
          key: _form,
          child: LbPage(
            children: [
              GuideCard(
                pageKey: 'particulars',
                prefs: widget.store.prefs,
                setPref: widget.store.setPref,
                steps: const [
                  ['Copy the figures from the ship\'s stability booklet: name, length between perpendiculars, beam, lightship.'],
                  ['Draft marks: how far each set of marks is from its perpendicular, and the midship marks from midships. TrimStab uses these to correct the drafts you read.'],
                  ['Tick the box if your booklet measures LCG and LCF plus = forward. TrimStab converts for you.'],
                  ['Press ', Icons.save, 'Save. Then fill Step 2, the hydrostatic table.'],
                ],
              ),
              const SizedBox(height: 16),
              TwoUp(main, marks),
              const SizedBox(height: 24),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Save'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
