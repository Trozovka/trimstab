# Final trimming: splitting the last pours between the holds

By John Winsome Munar, Master Mariner

The last hour of loading is where the trim is made or lost. The loader is waiting, and the Chief Officer has the draft check in hand and the last few hundred tonnes to place. The officer must say how much goes in which hold to finish at the trim and draft agreed. Once the cargo is in, taking it out again costs hours.

The method below follows the standard textbook practice. The ship's stability booklet and hydrostatic tables come first, and the holds must be able to take the weight (room, tank top strength, the approved loading plan) before any order is given.

## The two equations

With the cargo left (W) to go into a forward hold and an aft hold, there are two unknowns, the weight in the forward hold (wF) and the weight in the aft hold (wA). Two facts give two equations.

The weights add up:

wF + wA = W

The moment about the centre of flotation must give the change of trim wanted:

wF x dF + wA x dA = (wanted trim minus present trim) x MCTC x 100

Here dF and dA are the distances of each hold's centre (its LCG) from the LCF, not from midships. Trim is in metres, MCTC in mt-m per cm. The sign rule here: distances aft of the LCF and trim by the stern are plus, forward and by the head are minus.

Solve the pair:

wA = (moment needed minus W x dF) / (dA minus dF), and wF = W minus wA

Then work the final drafts the normal way:

- sinkage = W / (TPC x 100)
- change of trim = sum of (weight x distance from the LCF) / (MCTC x 100)
- forward change = change of trim x (distance of the LCF from the forward perpendicular) / LBP
- aft change = change of trim x (distance of the LCF from the aft perpendicular) / LBP

## Which TPC, MCTC and LCF

They are not the figures at the present draft. The ship will be deeper when the trimming is done. The textbook way for a weight of this size is to take them at the draft half way between the present and the final true mean draft (the draft at the LCF). Then correct TPC and MCTC to the dock water: TPC x dock density / 1.025, and the same for MCTC. In brackish water both are a little smaller than in the table.

This holds for the last pours, a small part of the displacement. It does not hold for a whole cargo loaded from a light condition. Over many metres of draft the LCF, TPC and MCTC all change, and one set of figures taken half way can put the trim out by a metre or more. For a whole cargo, work the final condition itself:

- total displacement and its LCG, from all the weights on board
- mean draft from the displacement table, for that displacement in the dock water
- trim = displacement x (LCG minus LCB) / (MCTC x 100), with LCB and MCTC taken at the final draft
- forward and aft drafts from that trim, about the LCF at the final draft

That is the work of the approved loading instrument. The two equations above are for finishing.

## A worked example

Made-up figures for a handymax bulk carrier, LBP 180.00 m. Present drafts at the perpendiculars from the draft check: forward 10.60 m, aft 11.25 m, trim 0.65 m by the stern. Dock water 1.020. Cargo left 1,500 mt. Wanted: trim 0.30 m by the stern. Hold No.1 LCG 62.0 m forward of midships, hold No.5 LCG 38.0 m aft of midships.

Present true mean draft 10.920 m. Hydrostatics taken at 11.06 m and corrected to 1.020: TPC 53.375, MCTC 647.09, LCF 1.436 m forward of midships.

Moment needed: (0.30 minus 0.65) x 647.09 x 100 = 22,648 mt-m by the head.

Distances from the LCF: No.1 is 62.0 minus 1.436 = 60.564 m forward. No.5 is 38.0 plus 1.436 = 39.436 m aft. Between them 100.000 m.

wA = (1,500 x 60.564 minus 22,648) / 100.000 = 682.0 mt in No.5
wF = 1,500 minus 682.0 = 818.0 mt in No.1

To prove it: sinkage 1,500 / 5,337.5 = 0.2810 m. Change of trim 35.0 cm by the head. Forward change 0.35 x 88.564 / 180 = 0.1722 m deeper; aft change 0.35 x 91.436 / 180 = 0.1778 m shallower.

Final forward 10.60 + 0.2810 + 0.1722 = 11.053 m. Final aft 11.25 + 0.2810 minus 0.1778 = 11.353 m. Trim 0.300 m by the stern, as wanted.

Pour the forward hold first and she will be at about 11.13 m forward and 11.01 m aft, 12 cm by the head, before No.5 brings her back. Know that before you see it on the marks.

## A third hold already fixed

Often one hold has a tonnage fixed already: a hold to be topped off, or a figure from the loading plan. Then there are three holds and still two equations, so one hold must be set by the officer. Take its weight and its moment off first:

- cargo left = W minus w set
- moment left = moment needed minus w set x (its distance from the LCF)

and solve the other two holds as before. In the example, with 500 mt set in No.3 (LCG 12.0 m forward), No.1 takes 568.0 mt and No.5 takes 432.0 mt. The final drafts are the same, because the total weight and the total moment are the same.

Two holds close together cannot change the trim between them. If the two solved holds are within half a metre of each other the answer means nothing. And the equations will happily give a minus figure: a hold that would have to discharge while the ship is loading. That is a sign to change the holds or the wanted trim, not to pour.

## Trimming to a required draft at the midship marks

Sometimes the requirement is not a tonnage but a draft: finish at, say, 11.20 m at the midship marks with 0.30 m by the stern. The quick way is "draft still to go x TPC". It is wrong whenever the trim changes and the LCF is off midships.

The ship turns about the LCF, not about midships. When the trim changes, midships moves up or down by the change of trim x LCF / LBP, before any sinkage. A midship mark off midships moves again with the trim.

Same ship, same present drafts. The midship marks are 0.60 m abaft midships, and there is no hog or sag. The present draft at the midship marks is 10.9272 m.

Quick way: (11.2000 minus 10.9272) x 5,337.3 = 1,456 mt.

Worked properly, the cargo still to load is 1,477.3 mt (No.1 809.0 mt, No.5 668.3 mt). The 21 mt difference comes from two small effects. The trim comes off by 0.35 m about an LCF 1.435 m forward of midships: midships rises 0.35 x 1.435 / 180 = 0.28 cm. The midship marks, 0.60 m abaft midships, read 0.60 x 0.35 / 180 = 0.12 cm less again. Together that is 0.40 cm, or 21 mt at this TPC. Finish with the quick figure and the ship is 4 mm short of the midship draft wanted. Draft limits are rarely that tight, but a cargo figure is.

If the survey showed hog or sag, the usual practice is to take it as unchanged by the last few hundred tonnes.

## Common mistakes

- **Levers from midships instead of from the LCF.** In the example that puts 703.5 mt in No.5 instead of 682.0 mt, and the ship finishes 3.3 cm off the wanted trim.
- **Hydrostatics at the present draft**, or TPC and MCTC taken from the table without the dock water density.
- **Drafts at the marks used as drafts at the perpendiculars.** The trim equations are for the perpendiculars. Correct the draft check first.
- **Forgetting the pour order.** The ship passes through other trims on the way. Confirm the air draft and the loader's reach for the first pour.
- **Not confirming each hold's room and tank top limit** before the figure is given to the shore.

## How TrimStab shows it

The Trimming page (Pro) has three ways, chosen at its top: the target mean draft for the draft check, trimming by tonnage in any two holds with an optional third hold already fixed, and trimming from a required draft at the midship marks. "Last survey" fills the present drafts at the perpendiculars, the hog or sag and the dock water density from the last draft survey.

It shows the TPC, MCTC and LCF it used and the draft they were taken at, the moment needed, the split, the sinkage, the change of trim and the final drafts. The drafts after each pour but the last are listed, so they can be compared with the marks before the last pour. From a required draft it also gives the final drafts at all three marks, and works the total a second way, by the difference of the table displacements.

When there is no usable answer it says so in plain words and gives no figure: two holds at the same position, a hold that would have to discharge while loading, more than the room typed for a hold. These three ways are for the last pours only, not for a whole cargo from a light ship. TrimStab does not plan the loading sequence and does not work hull strength. Those belong to the approved loading instrument and the loading manual.

If a figure looks wrong, write to hello@captainmunar.com.

captainmunar.com/trim-and-stability-calculator/
