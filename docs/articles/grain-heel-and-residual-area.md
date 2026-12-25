# Grain stability without a table: the angle of heel and the residual area

By John Winsome Munar, Master Mariner

Most grain loading manuals give a table of allowable heeling moments. Read the table, compare, and you are done. Some manuals do not have one, and sometimes the condition falls outside it. Then the International Grain Code asks for the real thing: the statical stability diagram after the grain has shifted, and three figures from it. Few officers do this every voyage, and it is easy to get a figure that looks right and is not.

The method below follows the standard textbook practice and the criteria of the IMO International Grain Code. The ship's approved grain loading manual and stability booklet come first for every figure.

## The three criteria

After the assumed shift of grain, the Grain Code requires:

- the angle of heel not more than 12 degrees (for a ship built on or after 1 January 1994, not more than the angle at which the deck edge goes under, if that is less);
- the residual area between the righting arm curve and the heeling arm curve, up to the limit described below, not less than 0.075 metre-radians (4.3 metre-degrees, or 14.1 foot-degrees in an English unit booklet);
- the GM, corrected for free surface, not less than 0.30 m.

## Step 1. The grain heeling arm

Start from the total grain heeling moment of the condition, worked hold by hold from the manual (volumetric heeling moment x factor / stowage factor). Then:

lambda 0 = total grain heeling moment / displacement

lambda 40 = 0.8 x lambda 0

Lambda 0 is the heeling arm at upright, lambda 40 the arm at 40 degrees. The Grain Code draws the heeling arm as a straight line between the two. It falls off because the shifted grain acts with less lever as the ship heels.

## Step 2. The righting arm curve

The cross curves (KN) are read at the displacement of the condition, at each angle the booklet gives. The Grain Code wants enough angles to draw the curve properly, and curves at 12 and 40 degrees among them. If the displacement falls between two rows, interpolate. Then at each angle:

GZ = KN minus KG fluid x sin (angle)

Use the fluid KG, with the free surface correction in it. If the booklet gives GZ curves for an assumed KG instead of KN, correct them: GZ = GZ at the assumed KG minus (KG fluid minus assumed KG) x sin (angle).

## Step 3. The angle of heel

The angle of heel is where the GZ curve first meets the heeling arm. Between upright and that angle the heeling arm is larger than GZ; past it, GZ is larger.

The small-angle formula, tan (heel) = heeling moment / (displacement x GM), is a rough guide only. It assumes GZ grows in a straight line, which it does not.

## Step 4. The residual area

The residual area is the area between the two curves, from the angle of heel up to the least of three angles:

- 40 degrees;
- the angle of flooding (where openings that cannot be closed weathertight go under);
- the angle of the greatest difference between the two curves.

The third limit is the one people forget. When the GZ curve flattens before 40 degrees, the gap between the curves is largest there, and the area stops there. Area past that point is not counted.

Work the area with Simpson's first rule on the difference GZ minus heeling arm. With the angle interval in radians the answer is in metre-radians.

## A worked example

Made-up figures for a handymax bulk carrier loaded with wheat. Displacement 53,457.7 mt, KG fluid 9.219 m, KM 12.40 m, so GM 3.181 m. Total grain heeling moment 14,186.0 mt-m. Angle of flooding beyond 40 degrees.

lambda 0 = 14,186.0 / 53,457.7 = 0.2654 m
lambda 40 = 0.8 x 0.2654 = 0.2123 m

KN read at this displacement, and the working. Only the 10 degree steps are shown, to keep the example short; for the form, add the 12 degree curve:

| Angle | KN m | KG fluid x sin m | GZ m | Heeling arm m | GZ minus arm m |
|---|---|---|---|---|---|
| 0 | 0 | 0 | 0 | 0.2654 | minus 0.2654 |
| 10 | 2.170 | 1.601 | 0.569 | 0.2521 | 0.3170 |
| 20 | 4.250 | 3.153 | 1.097 | 0.2388 | 0.8579 |
| 30 | 6.050 | 4.610 | 1.440 | 0.2256 | 1.2147 |
| 40 | 7.420 | 5.926 | 1.494 | 0.2123 | 1.2816 |

**Angle of heel.** The crossing lies between 0 and 10 degrees. By straight line: 10 x 0.2654 / (0.2654 + 0.3170) = 4.56 degrees. On a smooth curve through the KN figures it comes to 4.59 degrees. The small-angle formula gives 4.77 degrees. All well inside 12.

**Residual area by hand.** Simpson's first rule from 0 to 40 degrees, interval 10 degrees = 0.17453 rad:

0.17453 / 3 x (minus 0.2654 + 4 x 0.3170 + 2 x 0.8579 + 4 x 1.2147 + 1.2816) = 0.5154 m-rad

That includes the small minus area from 0 to the angle of heel. Add it back, as a triangle: 0.5 x 0.2654 x 0.0795 rad = 0.0106. Area from the angle of heel to 40 degrees: about 0.526 m-rad.

**But look at the last two columns.** From 30 to 40 degrees GZ hardly rises. On the smooth curve the difference between the curves is largest at about 37 degrees and falls a little after it. So the area stops at 37 degrees, not 40. With steps of 10 degrees the exact place of that peak is only as good as the curve drawn through the points, so when the last two differences are close, read KN at 35 degrees as well. The last three degrees are worth about 1.28 x 0.052 rad = 0.067 m-rad, and the residual area is about 0.459 m-rad. TrimStab, on the smooth curve, gives 0.4595 m-rad up to 37.0 degrees.

Required 0.075 m-rad. The ship complies on all three counts, with a wide margin. On a ship with a smaller margin, those three degrees could be the whole margin.

The AMSA form has a short test for the same thing, its Table 9: GZ at 40 degrees minus 0.8 x heeling moment / displacement must be more than 0.307 m. Here that is 1.494 minus 0.212 = 1.282 m. But the short test is enough only when the GZ curve is of normal form, with its greatest GZ and the angle of flooding at 40 degrees or more. On this ship the greatest GZ comes a little before 40, so the area itself must be worked, as above.

## Common mistakes

- **GZ built on the solid KG.** The free surface correction belongs in the KG fluid used for the curve and for the GM.
- **KN read at the wrong displacement**, or at the nearest row instead of between two rows.
- **The area always run to 40 degrees.** Stop at the angle of flooding or the greatest difference if either comes first.
- **The angle of heel from the small-angle formula alone.**
- **Units mixed.** Simpson's rule with degree intervals gives metre-degrees. Divide by 57.3 for metre-radians, or compare with 4.3. An English unit booklet works in foot-degrees against 14.1.
- **A booklet GZ curve at an assumed KG used without the correction.**

## How TrimStab shows it

On the grain page (Pro), when the manual has no allowable moment table, the officer types in KN at the angles of the booklet's cross curves, for the two displacement rows around the condition, with the angle of flooding and the deck edge angle if the booklet gives them. TrimStab interpolates KN to the displacement, builds GZ at the fluid KG, draws the two curves with the residual area shaded, and lists the working: lambda 0, lambda 40, the angle of heel, the angle the area runs to and why, and the area. It also gives the same area by straight lines between the typed angles, as a rough comparison with the smooth curve.

If the KN figures stop before the curves have stopped drawing apart, it asks for KN at a larger angle and gives no area. If the GZ curve never reaches the heeling arm, it says so plainly: after a shift of grain the ship would not come to rest. The officer can also type the angle and the area from the ship's own diagram instead.

The figures go to their boxes on the NCB form, the AMSA form or the Grain Code summary, and the whole working can be saved as Excel or printed. TrimStab is a calculation guide. The approved manual, the approved loading computer where one is fitted, and the signed official form come first.

If a figure looks wrong, write to hello@captainmunar.com.

captainmunar.com/trim-and-stability-calculator/
