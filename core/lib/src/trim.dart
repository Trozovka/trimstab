/// Loading, discharging, shifting and trimming (any number of holds/tanks),
/// plus density change. Sign rule: positions + aft of midships; trim + by stern;
/// weights + loaded, - discharged.
library;

import 'hydrostatics.dart';

class Drafts {
  final double fwd, aft; // at perpendiculars, m
  const Drafts(this.fwd, this.aft);
  double get mean => (fwd + aft) / 2;
  double get trim => aft - fwd;
}

/// Draft at the LCF (true mean draft) from drafts at perpendiculars.
double trueMeanDraft(Drafts d, double lcf, double lbp) =>
    d.mean + d.trim * lcf / lbp;

/// Split a change of trim into forward and aft draft changes about the LCF.
Drafts splitTrim(double changeOfTrim, double lcf, double lbp) => Drafts(
      -changeOfTrim * (lbp / 2 + lcf) / lbp,
      changeOfTrim * (lbp / 2 - lcf) / lbp,
    );

class Weight {
  final String name;
  final double tonnes; // + load, - discharge
  final double lcg; // m from midships, + aft
  const Weight(this.name, this.tonnes, this.lcg);
}

class Shift {
  final double tonnes;
  final double fromLcg, toLcg;
  const Shift(this.tonnes, this.fromLcg, this.toLcg);
}

class WeightResult {
  final Drafts initial, finalDrafts;
  final double totalWeight; // t
  final double sinkage; // m, + deeper
  final double changeOfTrim; // m, + by stern
  final double tpc, mctc, lcf; // used, corrected to density
  final double hydroDraft; // draft (SW) at which hydrostatics were taken
  const WeightResult({
    required this.initial,
    required this.finalDrafts,
    required this.totalWeight,
    required this.sinkage,
    required this.changeOfTrim,
    required this.tpc,
    required this.mctc,
    required this.lcf,
    required this.hydroDraft,
  });
}

/// Final drafts after loading/discharging/shifting. Hydrostatics are taken
/// at the average of the initial and final true mean drafts (two passes),
/// with TPC and MCTC corrected to the water [density].
WeightResult applyWeights({
  required HydroTable hydro,
  required double lbp,
  required Drafts initial,
  required double density,
  List<Weight> weights = const [],
  List<Shift> shifts = const [],
}) {
  final w = weights.fold<double>(0, (s, x) => s + x.tonnes);
  var hDraft = trueMeanDraft(initial, hydro.atDraft(initial.mean).lcf, lbp);
  late double tpc, mctc, lcf, sink, cot;
  for (var pass = 0; pass < 3; pass++) {
    final h = hydro.atDraft(hDraft.clamp(hydro.minDraft, hydro.maxDraft));
    tpc = h.tpc * density / 1.025;
    mctc = h.mctc * density / 1.025;
    lcf = h.lcf;
    sink = w / (tpc * 100);
    var moment = 0.0;
    for (final x in weights) {
      moment += x.tonnes * (x.lcg - lcf);
    }
    for (final s in shifts) {
      moment += s.tonnes * (s.toLcg - s.fromLcg);
    }
    cot = moment / (mctc * 100);
    final tmd0 = trueMeanDraft(initial, lcf, lbp);
    hDraft = tmd0 + sink / 2; // mean of initial and final true mean draft
  }
  final split = splitTrim(cot, lcf, lbp);
  final fin = Drafts(initial.fwd + sink + split.fwd, initial.aft + sink + split.aft);
  return WeightResult(
    initial: initial,
    finalDrafts: fin,
    totalWeight: w,
    sinkage: sink,
    changeOfTrim: cot,
    tpc: tpc,
    mctc: mctc,
    lcf: lcf,
    hydroDraft: hDraft,
  );
}

class TwoHoldResult {
  final double fwdHoldTonnes, aftHoldTonnes;
  final WeightResult check;
  const TwoHoldResult(this.fwdHoldTonnes, this.aftHoldTonnes, this.check);
}

/// Load (or discharge, negative) [total] tonnes in two holds so the ship
/// ends at [targetTrim] (m, + stern). Any pair of holds may be chosen.
TwoHoldResult trimTwoHolds({
  required HydroTable hydro,
  required double lbp,
  required Drafts initial,
  required double density,
  required double total,
  required double targetTrim,
  required double fwdHoldLcg,
  required double aftHoldLcg,
}) {
  if (fwdHoldLcg >= aftHoldLcg) {
    throw ArgumentError('Pick the forward hold first, then the aft hold.');
  }
  // Hydrostatics depend only on total weight (sinkage), so take them from a
  // trial run with the whole weight at the LCF.
  final trial = applyWeights(
      hydro: hydro, lbp: lbp, initial: initial, density: density,
      weights: [Weight('trial', total, 0)]);
  final lcf = trial.lcf, mctc = trial.mctc;
  final neededMoment = (targetTrim - initial.trim) * mctc * 100;
  final dF = fwdHoldLcg - lcf, dA = aftHoldLcg - lcf;
  // wF + wA = total ; wF*dF + wA*dA = neededMoment
  final wA = (neededMoment - total * dF) / (dA - dF);
  final wF = total - wA;
  final check = applyWeights(
      hydro: hydro, lbp: lbp, initial: initial, density: density,
      weights: [Weight('fwd hold', wF, fwdHoldLcg), Weight('aft hold', wA, aftHoldLcg)]);
  return TwoHoldResult(wF, wA, check);
}

class DensityChangeResult {
  final Drafts initial, finalDrafts;
  final double sinkage, changeOfTrim;
  const DensityChangeResult(this.initial, this.finalDrafts, this.sinkage, this.changeOfTrim);
}

/// Same ship, same displacement, moving from water [rho1] to [rho2]
/// (e.g. sea to river). Textbook method (ship-shaped, not the box-ship
/// shortcut d2 = d1 x rho1/rho2): parallel sinkage from TPC in the first
/// water, then change of trim because the added layer's buoyancy acts at the
/// LCF, not the LCB, using MCTC in the new water.
DensityChangeResult densityChange({
  required HydroTable hydro,
  required double lbp,
  required Drafts initial,
  required double rho1,
  required double rho2,
}) {
  final h0 = hydro.atDraft(initial.mean);
  final tmd = trueMeanDraft(initial, h0.lcf, lbp);
  final h = hydro.atDraft(tmd);
  final disp = h.displacement * rho1 / 1.025;
  final tpc1 = h.tpc * rho1 / 1.025;
  final sinkage = disp * (rho1 - rho2) / (rho2 * tpc1 * 100);
  final hm = hydro.atDraft(tmd + sinkage / 2);
  final mctc2 = hm.mctc * rho2 / 1.025; // MCTC in the new water (textbook)
  final cot = disp * (rho1 - rho2) / rho2 * (hm.lcb - hm.lcf) / (mctc2 * 100);
  final split = splitTrim(cot, hm.lcf, lbp);
  return DensityChangeResult(
    initial,
    Drafts(initial.fwd + sinkage + split.fwd, initial.aft + sinkage + split.aft),
    sinkage,
    cot,
  );
}

class TargetDraftResult {
  final double finalDisplacement, trimmingCargo, beltError;
  final double displacementAtCheck; // final - trimming cargo (as planned)
  final double draftSW; // salt-water draft for that displacement
  final double draftInWater; // same displacement, in the dock water
  final double beltSinkage; // m, draft change for the belt error (+ = shallower)
  final double targetDraft; // m, mean draft to expect at the draft check
  final double tpc; // t/cm at the target, in the dock water (for reference)
  const TargetDraftResult({
    required this.finalDisplacement,
    required this.trimmingCargo,
    required this.beltError,
    required this.displacementAtCheck,
    required this.draftSW,
    required this.draftInWater,
    required this.beltSinkage,
    required this.targetDraft,
    required this.tpc,
  });
}

/// Target mean draft for the draft check before final trimming.
/// Final displacement less the cargo kept for trimming gives the displacement
/// at the check. Its draft in the dock water is read from the table through
/// the salt-water equivalent displacement (exact, no TPC step). A belt
/// (shore scale) error, + when the shore figure is more than actually loaded,
/// makes the ship float that much lighter.
TargetDraftResult targetDraft({
  required HydroTable hydro,
  required double finalDisplacement,
  required double trimmingCargo,
  required double density,
  double beltError = 0,
}) {
  final atCheck = finalDisplacement - trimmingCargo;
  final sw = hydro.draftForDisplacement(atCheck);
  final inWater = hydro.draftForDisplacement(atCheck * 1.025 / density);
  final target = hydro.draftForDisplacement((atCheck - beltError) * 1.025 / density);
  return TargetDraftResult(
    finalDisplacement: finalDisplacement,
    trimmingCargo: trimmingCargo,
    beltError: beltError,
    displacementAtCheck: atCheck,
    draftSW: sw,
    draftInWater: inWater,
    beltSinkage: inWater - target,
    targetDraft: target,
    tpc: hydro.atDraft(target).tpc * density / 1.025,
  );
}
