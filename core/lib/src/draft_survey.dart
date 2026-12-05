/// Draft survey (initial / final), following the standard method
/// (UNECE draught survey code; Barrass, Ship Stability for Masters and Mates).
library;

import 'hydrostatics.dart';

/// Where the draft marks are, measured from the perpendiculars.
class DraftMarks {
  /// Forward marks: metres ABAFT the forward perpendicular (+), or forward of it (-).
  final double fwdAbaftFP;

  /// Midship marks: metres ABAFT midships (+), or forward of it (-).
  final double midAbaftMidships;

  /// Aft marks: metres FORWARD of the aft perpendicular (+), or abaft it (-).
  final double aftForwardOfAP;

  const DraftMarks({
    required this.fwdAbaftFP,
    required this.midAbaftMidships,
    required this.aftForwardOfAP,
  });
}

class DraftReadings {
  final double fwdPort, fwdStbd, midPort, midStbd, aftPort, aftStbd;
  const DraftReadings({
    required this.fwdPort,
    required this.fwdStbd,
    required this.midPort,
    required this.midStbd,
    required this.aftPort,
    required this.aftStbd,
  });
  double get fwd => (fwdPort + fwdStbd) / 2;
  double get mid => (midPort + midStbd) / 2;
  double get aft => (aftPort + aftStbd) / 2;
}

class SurveyInput {
  final DraftReadings readings;
  final double density; // t/m3 of the water alongside
  final double deductibles; // t: FO + DO + FW + ballast + others on board
  const SurveyInput({
    required this.readings,
    required this.density,
    required this.deductibles,
  });
}

class SurveyResult {
  final double fwdCorr, midCorr, aftCorr; // corrections to perpendiculars, m
  final double fwdPerp, midPerp, aftPerp; // drafts at perpendiculars, m
  final double apparentTrim, trueTrim; // m, + by the stern
  final double hogSag; // m, + = sagging (midships deeper than mean of ends)
  final double quarterMean; // m, (F + A + 6M) / 8
  final double displacementTable; // t, SW, at quarter mean
  final double tpc, lcf, mctcPlus, mctcMinus;
  final double firstTrimCorr, secondTrimCorr; // t
  final double displacementSW; // t, after trim corrections, SW
  final double densityCorr; // t
  final double displacement; // t, in the water alongside
  final double netDisplacement; // t, displacement - deductibles

  const SurveyResult({
    required this.fwdCorr,
    required this.midCorr,
    required this.aftCorr,
    required this.fwdPerp,
    required this.midPerp,
    required this.aftPerp,
    required this.apparentTrim,
    required this.trueTrim,
    required this.hogSag,
    required this.quarterMean,
    required this.displacementTable,
    required this.tpc,
    required this.lcf,
    required this.mctcPlus,
    required this.mctcMinus,
    required this.firstTrimCorr,
    required this.secondTrimCorr,
    required this.displacementSW,
    required this.densityCorr,
    required this.displacement,
    required this.netDisplacement,
  });
}

/// One draft survey (initial or final).
SurveyResult draftSurvey({
  required HydroTable hydro,
  required double lbp,
  required DraftMarks marks,
  required SurveyInput input,
}) {
  final r = input.readings;
  final lbm = lbp - marks.fwdAbaftFP - marks.aftForwardOfAP;
  if (lbm <= 0) throw ArgumentError('Draft mark distances are larger than LBP.');
  final apparentTrim = r.aft - r.fwd;

  // Corrections to the perpendiculars (observed trim over length between marks).
  final fwdCorr = -marks.fwdAbaftFP * apparentTrim / lbm;
  final aftCorr = marks.aftForwardOfAP * apparentTrim / lbm;
  final midCorr = -marks.midAbaftMidships * apparentTrim / lbm;

  final fwdPerp = r.fwd + fwdCorr;
  final aftPerp = r.aft + aftCorr;
  final midPerp = r.mid + midCorr;
  final trueTrim = aftPerp - fwdPerp;
  final hogSag = midPerp - (fwdPerp + aftPerp) / 2;
  final qm = (fwdPerp + aftPerp + 6 * midPerp) / 8;

  final h = hydro.atDraft(qm);
  // First trim correction (layer correction, to the LCF), + aft LCF with stern trim adds.
  final first = trueTrim * h.lcf * h.tpc * 100 / lbp;
  // Second trim correction (Nemoto), MCTC 0.5 m above and below the quarter mean.
  final mPlus = hydro.atDraft(qm + 0.5).mctc;
  final mMinus = hydro.atDraft(qm - 0.5).mctc;
  final second = 50 * trueTrim * trueTrim * (mPlus - mMinus) / lbp;

  final dispSW = h.displacement + first + second;
  final densityCorr = dispSW * (input.density - 1.025) / 1.025;
  final disp = dispSW + densityCorr;

  return SurveyResult(
    fwdCorr: fwdCorr,
    midCorr: midCorr,
    aftCorr: aftCorr,
    fwdPerp: fwdPerp,
    midPerp: midPerp,
    aftPerp: aftPerp,
    apparentTrim: apparentTrim,
    trueTrim: trueTrim,
    hogSag: hogSag,
    quarterMean: qm,
    displacementTable: h.displacement,
    tpc: h.tpc,
    lcf: h.lcf,
    mctcPlus: mPlus,
    mctcMinus: mMinus,
    firstTrimCorr: first,
    secondTrimCorr: second,
    displacementSW: dispSW,
    densityCorr: densityCorr,
    displacement: disp,
    netDisplacement: disp - input.deductibles,
  );
}

/// Ship's constant from an initial (light or ballast) survey.
double shipsConstant(SurveyResult initial, double lightship) =>
    initial.netDisplacement - lightship;

/// Cargo loaded (+) or discharged (-) between two surveys.
double cargoBetween(SurveyResult initial, SurveyResult finalSurvey) =>
    finalSurvey.netDisplacement - initial.netDisplacement;
