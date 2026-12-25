# Grain heeling moments and the allowable moment: working the grain stability form

By John Winsome Munar, Master Mariner

Grain runs. It settles on passage, voids open under the deck and the hatch covers, the ship rolls, and the surface can shift to one side and stay there. Ships have been lost that way. The International Grain Code asks the Master to prove before sailing that the ship can take that shift. On most bulk carriers the proof is a form: a few pages of weights, moments and heeling moments, worked from the ship's grain loading manual.

The method below follows the standard textbook practice and the IMO International Code for the Safe Carriage of Grain in Bulk (the Grain Code). The ship's approved grain loading manual comes first for every figure. Where a port authority has its own form (in the USA the NCB form, in Australia AMSA form 226), its instructions decide what goes in which box.

## Step 1. Weight and moment of each hold

weight = grain cubic / stowage factor

moment = weight x VCG

A filled hold is always taken at its full, trimmed cubic and the VCG the manual gives for the filled hold, even if the ends are not trimmed. A partly filled hold is taken at the cubic actually used, read in the manual's ullage table at the grain level, and the VCG for that level. The stowage factor is in m3/mt (or ft3/LT in an English unit booklet).

## Step 2. The ship's KG, with free surface

Add the light ship, the constant and every tank (weight x VCG). Then:

KG = total moment / displacement

free surface correction = sum of free surface moments / displacement

KG fluid = KG + free surface correction

GM = KM minus KG fluid

KM is read at the displacement of that condition. The Grain Code minimum GM is 0.30 m. The NCB form asks for the greater of 0.30 m and the intact and damage minimums of the booklet.

## Step 3. The grain heeling moment of each hold

The manual gives a volumetric heeling moment for each hold, in m4: the moment of the shifted grain volume. For a filled hold there is one figure for trimmed ends and another, larger, for untrimmed ends. For a partly filled hold it changes with the ullage.

grain heeling moment = volumetric heeling moment x factor / stowage factor

The factor makes up for the rise of G when the grain surface shifts and tilts:

- 1.00 for a filled hold when the VCG used is the volumetric centre of the whole hold (V)
- 1.06 for a filled hold when the VCG used is the centre of the cargo itself (C)
- 1.12 for a partly filled hold
- none when the manual says its moments already include the correction

Read in the manual whether its centres are C or V. AMSA form 226 says to presume V when the manual does not state it. The AMSA form also needs no factor on a partly filled hold when the V centre of the full hold was used for it. If in doubt, use 1.12: it is the safe side.

Add the holds: that is the total grain heeling moment of the condition.

## Step 4. Compare with the allowable

Most manuals give a table of maximum allowable heeling moments by displacement and KG. The ship complies when the total grain heeling moment is not more than the allowable, and GM is not less than the minimum. The table must be entered with the fluid KG.

The condition seldom falls on a row. Take the two displacement rows around it and the two KG columns around it: four figures. Interpolate across KG in each row, then across displacement.

Work every condition the form asks for: departure, arrival, and on the NCB form an intermediate one when ballast or fuel is taken on the way.

## A worked example

Made-up figures for a handymax bulk carrier with five holds, wheat at a stowage factor of 1.30 m3/mt, C centres. Holds 1, 2, 4 and 5 filled with trimmed ends; hold 3 partly filled with the surface level.

| Hold | Cubic m3 | VCG m | Weight mt | Moment mt-m | Vol. HM m4 | Factor | Grain HM mt-m |
|---|---|---|---|---|---|---|---|
| 1 | 10,400 | 9.80 | 8,000.0 | 78,400.0 | 1,050 | 1.06 | 856.2 |
| 2 | 12,600 | 9.40 | 9,692.3 | 91,107.7 | 1,320 | 1.06 | 1,076.3 |
| 3 (partly) | 6,200 | 5.10 | 4,769.2 | 24,323.1 | 11,800 | 1.12 | 10,166.2 |
| 4 | 12,600 | 9.40 | 9,692.3 | 91,107.7 | 1,320 | 1.06 | 1,076.3 |
| 5 | 11,900 | 9.55 | 9,153.8 | 87,419.2 | 1,240 | 1.06 | 1,011.1 |
| Cargo | | | 41,307.7 | 372,357.7 | | | 14,186.0 |

Hold 1, line by line: 10,400 / 1.30 = 8,000.0 mt; 8,000.0 x 9.80 = 78,400.0 mt-m; 1,050 x 1.06 / 1.30 = 856.2 mt-m.

Departure condition:
- light ship 10,350 mt at 10.80 m: 111,780.0
- constant 220 mt at 8.50 m: 1,870.0
- fuel oil 1,250 mt at 1.60 m: 2,000.0, free surface 1,150 mt-m
- diesel oil 120 mt at 7.50 m: 900.0, free surface 90 mt-m
- fresh water 210 mt at 12.00 m: 2,520.0, free surface 180 mt-m

Displacement 53,457.7 mt. Total moment 491,427.7 mt-m.

KG = 491,427.7 / 53,457.7 = 9.193 m
Free surface correction = 1,420 / 53,457.7 = 0.027 m
KG fluid = 9.219 m
KM at this displacement 12.40 m, so GM = 3.181 m. Not less than 0.30 m.

The allowable table, the four figures around the condition (made up):

| Displacement | KG 9.20 m | KG 9.40 m |
|---|---|---|
| 53,000 mt | 33,400 | 31,050 |
| 54,000 mt | 33,950 | 31,560 |

Across KG, the part is (9.2194 minus 9.20) / 0.20 = 0.097.
At 53,000 mt: 33,400 minus 2,350 x 0.097 = 33,172.0
At 54,000 mt: 33,950 minus 2,390 x 0.097 = 33,718.2
Across displacement, the part is 457.7 / 1,000 = 0.458:
33,172.0 + 546.1 x 0.458 = 33,422.0 mt-m allowable.

Total grain heeling moment 14,186.0 mt-m against 33,422.0 allowable: the ship complies, with 19,236 mt-m in hand.

Note where the moment comes from. One partly filled hold gives 10,166 of the 14,186. That is why slack holds are kept as few as the cargo plan allows.

## Common mistakes

- **The factor left out, or put in twice.** Choosing "the manual's moments already include the correction" when the manual does not say so puts the figure on the unsafe side. In hold 3 above, leaving out the 1.12 makes the moment 1,089 mt-m low.
- **C and V centres mixed up.** A filled hold with C centres needs 1.06; with V centres it needs none. Leaving out the 1.06 is also on the unsafe side.
- **The allowable read at the solid KG.** It must be the fluid KG. The free surface is part of the problem.
- **A filled hold taken at the cubic actually loaded** instead of its full, trimmed cubic.
- **The trimmed table used for a hold with untrimmed ends.**
- **Only the departure worked.** The arrival is often worse: the low fuel tanks are empty and G has risen. KM and the allowable must be read again for each condition.
- **The stowage factor of the paper, not of the cargo.** If the real cargo stows differently, the weights and the heeling moments both change.

## How TrimStab shows it

The grain page (Pro) follows the form of the place of loading, part by part: the NCB form with its addendum, AMSA 226, or the Grain Code criteria for another country. The officer types the figures from the grain loading manual in the yellow boxes; each box says where in the manual the figure is found. A hold's fixed figures (cubic, VCG, heeling moments trimmed and untrimmed) can be stored with the ship.

For each hold the officer says three things: filled or partly filled, ends trimmed or untrimmed, C or V centres. TrimStab then shows the factor and the reason for it, and which table of the manual to read. For a partly filled hold it interpolates between the two ullage rows typed. For the allowable it takes the four corner figures and shows both steps of the interpolation. It does not read beyond the rows typed: if the condition is outside them it says so and gives no figure.

Each answer names its box on the form. The whole working can be saved as an Excel worksheet or printed. TrimStab is a calculation guide and a working copy. The official form is filled and signed by the ship.

If a figure looks wrong, write to hello@captainmunar.com.

captainmunar.com/trim-and-stability-calculator/
