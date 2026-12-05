/// In-app help: plain text only, so it costs almost nothing in app size and
/// works offline at sea. The full guide with pictures goes on the website.
///
/// Each section: title, then paragraphs. A paragraph starting with "= " is a
/// formula line (shown in tabular figures).
class HelpSection {
  final String title;
  final List<String> body;
  const HelpSection(this.title, this.body);
}

class HelpGroup {
  final String title;
  final List<HelpSection> sections;
  const HelpGroup(this.title, this.sections);
}

const helpGroups = [
  HelpGroup('Getting started', [
    HelpSection('1. Add your ship', [
      'Ship tab, Step 1. From the stability booklet: length between perpendiculars, lightship, lightship KG, breadth, and where the draft marks are.',
      'Positions are metres from midships, plus = aft. If your booklet uses plus = forward, tick that box once in Step 1 and TrimStab converts everything you enter.',
    ]),
    HelpSection('2. Hydrostatic table', [
      'Step 2. In Excel or LibreOffice select the cells in this column order: draft, displacement, TPC, MCTC, LCB, LCF, KM (salt water). Copy, then press Paste from Excel.',
      'On joining, 0.5 m steps are enough. Fill 0.1 m steps on the first sea passage.',
      'TrimStab refuses a table with a draft entered twice or a displacement that does not rise. That catches most typing errors.',
    ]),
    HelpSection('3. Holds and tanks', [
      'Steps 3 and 4. Any number of holds and tanks, each with capacity, LCG and VCG. Tanks also take their largest free surface moment.',
    ]),
    HelpSection('4. Open a tool', [
      'If a tool needs more ship details, it tells you exactly which, with a Go to ship button.',
      'Every entry is saved as you type. A crash or a phone lock loses nothing.',
    ]),
  ]),
  HelpGroup('Tools', [
    HelpSection('Draft survey', [
      'Five steps: Drafts, Density, Deductibles, Read back, Result. Use Initial and Final; when both are filled the result is the cargo loaded or discharged.',
      'Drafts are entered in your walking order (change it under the menu, top right). Each mark can be metres or feet and inches. In a swell, add several readings; the mean is used.',
      'Read back shows every figure in large text to read aloud to the surveyor before you calculate.',
      'Compare with surveyor: enter their figure to see the difference in mt and per cent. Within 0.5 % is the usual tolerance.',
    ]),
    HelpSection('Trimming', [
      'Two holds: how much to put in each of any two holds to finish at the trim you want. Pick the holds in any order.',
      'Holds and tanks: final drafts after loading or discharging anywhere, including a free position by LCG.',
      'Last survey fills the present drafts from your last draft survey (drafts at the perpendiculars).',
      'Always check that each hold can take the weight (capacity, tank top strength) before you give the order.',
    ]),
    HelpSection('Stability (GM)', [
      'Enter the weight and VCG of each hold and tank. Turn on Slack for a tank that is neither full nor empty; its free surface moment is added.',
      'This is a simple GM check with the rolling period, not the full intact stability criteria (GZ curve). The approved loading computer remains the official tool.',
    ]),
  ]),
  HelpGroup('Method and formulas', [
    HelpSection('Signs used everywhere', [
      'Positions: metres from midships, plus = aft. Trim: plus = by the stern. Weights: plus = loaded, minus = discharged.',
    ]),
    HelpSection('Draft survey', [
      'Corrections to the perpendiculars use the observed (apparent) trim over the length between the marks:',
      '= LBM = LBP - forward mark distance - aft mark distance',
      '= correction = mark distance x apparent trim / LBM',
      'Mean of means (quarter mean), which allows for hog or sag:',
      '= QM = (F + A + 6 M) / 8',
      'The displacement at QM is read from the table (salt water), then corrected for trim and density:',
      '= 1st trim correction = true trim x LCF x TPC x 100 / LBP',
      '= 2nd trim correction = 50 x trim² x (MCTC at QM+0.5 - MCTC at QM-0.5) / LBP',
      '= density correction = displacement x (dock density - 1.025) / 1.025',
      '= net displacement = displacement - deductibles',
      '= constant = net displacement (initial) - lightship',
      '= cargo = final net displacement - initial net displacement',
      'Calculated drafts are shown to 5 decimals; observed drafts as read.',
    ]),
    HelpSection('Trimming', [
      'TPC and MCTC are corrected to the water density, and taken at the mean of the present and final true mean drafts:',
      '= sinkage = total weight / (TPC x 100)',
      '= change of trim = sum of weight x (LCG - LCF) / (MCTC x 100)',
      '= forward change = - change of trim x (LBP/2 + LCF) / LBP',
      '= aft change = change of trim x (LBP/2 - LCF) / LBP',
      'Two holds: the two unknown weights come from two equations:',
      '= w fwd + w aft = cargo',
      '= w fwd x (LCG fwd - LCF) + w aft x (LCG aft - LCF) = (target trim - present trim) x MCTC x 100',
    ]),
    HelpSection('Stability', [
      '= KG = sum of (weight x VCG) / displacement',
      '= free surface correction = sum of free surface moments / displacement',
      '= GM = KM - KG - free surface correction',
      'KM is read from the table at the draft for this displacement. Minimum GM shown: 0.15 m (IMO Intact Stability Code).',
      'Rolling period (IMO Intact Stability Code):',
      '= T = 2 x C x B / square root of GM',
      '= C = 0.373 + 0.023 x B / d - 0.043 x Lwl / 100',
    ]),
  ]),
  HelpGroup('Glossary', [
    HelpSection('Terms', [
      'AP / FP: aft and forward perpendiculars. LBP: length between them.',
      'LBM: length between the forward and aft draft marks.',
      'Apparent trim: aft mean minus forward mean draft, as read at the marks. True trim: the same at the perpendiculars.',
      'QM: quarter mean (mean of means) draft.',
      'Hog / sag: the middle of the ship higher / lower than the mean of the ends.',
      'TPC: tonnes per centimetre immersion. MCTC: moment to change trim 1 cm.',
      'LCF / LCB: longitudinal centre of flotation / buoyancy.',
      'KM: height of the metacentre above the keel. KG: height of the centre of gravity. GM: metacentric height.',
      'FSM: free surface moment of a slack tank. FSC: the rise of G it causes.',
      'Deductibles: ballast, fresh water, bunkers and other weights that are not cargo.',
      'Constant: unknown weights on board (stores, sediment, spares) found at the initial survey.',
    ]),
  ]),
  HelpGroup('References', [
    HelpSection('Sources', [
      "The ship's approved stability booklet and hydrostatic tables come first, always.",
      'Barrass, C.B. and Derrett, D.R. Ship Stability for Masters and Mates. Butterworth-Heinemann.',
      'UNECE. Code of Uniform Standards and Procedures for the Performance of Draught Surveys of Coal Cargoes.',
      'IMO. International Code on Intact Stability, 2008 (2008 IS Code).',
      'IMO. International Code for the Safe Carriage of Grain in Bulk (International Grain Code).',
    ]),
  ]),
];
