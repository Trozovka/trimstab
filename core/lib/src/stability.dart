/// Simple transverse stability and rolling period.
library;

import 'dart:math' as math;

import 'hydrostatics.dart';

class VWeight {
  final double tonnes, vcg, fsm; // fsm in t-m (0 if none)
  const VWeight(this.tonnes, this.vcg, [this.fsm = 0]);
}

class StabilityResult {
  final double displacement, kgSolid, fsc, kgFluid, km, gm;
  const StabilityResult(this.displacement, this.kgSolid, this.fsc, this.kgFluid, this.km, this.gm);
}

/// Simple transverse stability: GM = KM - KG - free surface correction.
/// KM taken from the table at the draft for this displacement in [density].
StabilityResult simpleGM({
  required HydroTable hydro,
  required double lightship,
  required double lightshipKg,
  required List<VWeight> items,
  required double density,
}) {
  var w = lightship, m = lightship * lightshipKg, fsm = 0.0;
  for (final i in items) {
    w += i.tonnes;
    m += i.tonnes * i.vcg;
    fsm += i.fsm;
  }
  final kg = m / w;
  final fsc = fsm / w;
  final draft = hydro.draftForDisplacement(w * 1.025 / density);
  final km = hydro.atDraft(draft).km;
  return StabilityResult(w, kg, fsc, kg + fsc, km, km - kg - fsc);
}

/// Rolling period (IMO Intact Stability Code): T = 2 C B / sqrt(GM),
/// C = 0.373 + 0.023 (B/d) - 0.043 (Lwl/100).
double rollingPeriod({required double beam, required double draft, required double lwl, required double gm}) {
  if (gm <= 0) throw ArgumentError('GM must be positive.');
  final c = 0.373 + 0.023 * (beam / draft) - 0.043 * (lwl / 100);
  return 2 * c * beam / math.sqrt(gm);
}
