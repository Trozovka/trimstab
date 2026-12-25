# From the draft marks to the cargo figure: the corrections of a draft survey

By John Winsome Munar, Master Mariner

A draft survey is simple to describe: read the drafts, find the displacement, take off everything that is not cargo. The hard part is the middle. Between the six readings and the table there are corrections, each with its own sign rule, in a fixed order. Get one sign wrong and the cargo figure moves by fifty tonnes, and nothing on the paper looks strange.

The method below follows the standard textbook practice and the UN/ECE Code of Uniform Standards and Procedures for the Performance of Draught Surveys of Coal Cargoes. The ship's own hydrostatic tables always come first.

## Step 1. Mean of port and starboard

Read the marks forward, midships and aft on both sides and take the mean at each place. In a swell, take several readings and use their mean.

## Step 2. Correct to the perpendiculars

The table is for drafts at the perpendiculars and at midships. The marks are seldom there. First the length between the marks:

LBM = LBP minus the forward mark distance minus the aft mark distance

Then each correction:

correction = mark distance x apparent trim / LBM

The apparent trim is the aft mean minus the forward mean, as read. Take the sign from a sketch, not from memory. Trimmed by the stern, a forward mark abaft the forward perpendicular reads deeper than the perpendicular, so its correction comes off. An aft mark forward of the aft perpendicular reads shallower, so its correction is added. A midship mark abaft midships reads a little deep, so its correction comes off. Trim by the head turns every sign over.

On a ship with two sets of aft marks, use the distance (and so the LBM) of the set you actually read.

## Step 3. True trim and the quarter mean

The true trim is the aft draft minus the forward draft at the perpendiculars. It is larger than the apparent trim.

A hull is seldom straight. Midships deeper than the mean of the ends is sag; shallower is hog. Take it between the corrected drafts, not at the marks. The standard method allows for it with the mean of means, the quarter mean:

QM = (F + A + 6 x M) / 8

F, A and M are the corrected drafts. Midships gets three quarters of the weight, on the usual assumption that the hull bends in a smooth curve. The deflection is measured on the marks, not calculated.

If the hydrostatic table is moulded (drafts from the top of the keel plate), take the keel plate thickness off the quarter mean before you enter the table. An extreme table needs nothing.

## Step 4. Displacement from the table

Read the displacement, TPC and LCF at the quarter mean, by straight line between the rows. Say which table you used: a 0.01 m table and a 0.2 m table do not give exactly the same figure.

## Step 5. First and second trim corrections

The table assumes an even keel. A trimmed ship turns about her centre of flotation, not midships.

First trim correction (mt) = true trim x LCF x TPC x 100 / LBP

Trim in metres, LCF in metres from midships, TPC in mt per cm. The sign rule: when the LCF and the trim are on the same side of midships (LCF aft, trim by the stern; or LCF forward, trim by the head) the correction is added. When they are on opposite sides it comes off.

Second trim correction (mt) = 50 x true trim squared x (MCTC at QM + 0.5 m minus MCTC at QM minus 0.5 m) / LBP

This one allows for the LCF moving as the ship trims. MCTC rises with draft on a normal hull, so the second correction is normally added, whichever way she is trimmed.

## Step 6. List

If the port and starboard midship drafts differ, a small list correction is used. The factor 6 is a convention, with the drafts in metres:

list correction (mt) = 6 x (difference of the midship drafts, m) x (TPC at the deeper side minus TPC at the shallower side)

It is always added. It is usually a fraction of a tonne, but give it its own line so the working adds up.

## Step 7. Density

The table is for salt water of 1.025. The dock water is lighter or heavier.

density correction = displacement x (dock water density minus 1.025) / 1.025

The order matters. The trim and list corrections are applied first, to the salt water displacement. The density correction is applied last, to the corrected figure.

## Step 8. Deductibles, constant and cargo

Take off ballast, fresh water, fuel, diesel and anything else known: that is the net displacement. At the initial survey, net displacement minus light ship is the constant. Cargo loaded is the final net displacement minus the initial. At a discharging port it is the initial minus the final.

## A worked example

Made-up figures for a handymax bulk carrier. LBP 180.00 m. Forward marks 3.20 m abaft the forward perpendicular, midship marks 0.60 m abaft midships, aft marks 6.40 m forward of the aft perpendicular. Final survey, dock water 1.012.

Means at the marks: forward 10.440 m, midships 10.810 m (port 10.79, starboard 10.83), aft 11.140 m. Apparent trim 0.700 m by the stern. LBM = 180.00 minus 3.20 minus 6.40 = 170.40 m.

Corrections:
- forward: 3.20 x 0.700 / 170.40 = 0.01315, off: 10.42685 m
- midships: 0.60 x 0.700 / 170.40 = 0.00246, off: 10.80754 m
- aft: 6.40 x 0.700 / 170.40 = 0.02629, on: 11.16629 m

True trim 0.73944 m by the stern. Mean of the ends 10.79657 m, so the ship is sagged 1.1 cm.

QM = (10.42685 + 11.16629 + 6 x 10.80754) / 8 = 10.80479 m

The table at 10.80479 m gives displacement 56,636.6 mt, TPC 53.483, LCF 1.283 m forward of midships. MCTC is 655.40 at 11.30479 m and 634.40 at 10.30479 m.

First trim correction: 0.73944 x 1.283 x 53.483 x 100 / 180 = 28.19 mt. LCF forward, trim by the stern: opposite sides, so it comes off.

Second trim correction: 50 x 0.73944 x 0.73944 x 21.00 / 180 = 3.19 mt, added.

List correction: TPC 53.498 at 10.83 m and 53.474 at 10.79 m: 6 x 0.04 x 0.024 = 0.01 mt.

Salt water displacement: 56,636.6 minus 28.19 plus 3.19 plus 0.01 = 56,611.6 mt.

Density correction: 56,611.6 x (1.012 minus 1.025) / 1.025 = 718.0 mt off. Displacement in the dock water 55,893.6 mt.

Deductibles 1,434.1 mt (fuel 845.2, diesel 92.4, fresh water 186.0, ballast 310.5). Net displacement 54,459.5 mt. With an initial net displacement of 10,612.3 mt, the cargo is 43,847.2 mt.

## Common mistakes

- **The LCF sign.** A table or a spreadsheet that shows the LCF forward but stores it without its minus will turn the first trim correction over. In this example that is 56 mt wrong. Read the sign rule written on the table every time.
- **Apparent trim instead of true trim** in the first trim correction. Here it gives 26.68 mt instead of 28.19 mt: 1.5 mt out for nothing.
- **No quarter mean.** Entering the table at the mean of the ends would read 44 mt less here, with only 1.1 cm of sag. On a ship hogged 15 cm in ballast it is far more.
- **The wrong mark distance**, for example the aft draft corrected with the forward mark's distance, or the deep aft mark used at a light draft.
- **Density first**, with the trim corrections added after it uncorrected. Here it puts the figure out by 0.3 mt; with a large trim it is more, and the two sheets will not agree.
- **A round constant** instead of the one measured at the initial survey.
- **A moulded table read without taking off the keel plate.**

## How TrimStab shows it

TrimStab works in this order and shows every line, to compare with the surveyor's sheet. Drafts go in your own walking order, in metres or feet and inches. A Read back page shows every figure in large text, to read aloud to the surveyor. The result lists the three perpendicular corrections, the true trim, the hog or sag, the quarter mean, the table figures used, each trim correction, the list line, the density correction, the deductibles and the net displacement. Calculated drafts are shown to five decimals, observed drafts as read.

It flags the traps beside the figure: a large port and starboard difference, an unusual hog or sag, an impossible density, a minus constant. A pasted table is tested for repeated drafts, a displacement that does not rise, and LCB and LCF signs that cannot both be right, which catches the hidden minus. A second aft mark and the keel plate of a moulded table are part of the ship data.

TrimStab is a second opinion. The approved tables, the approved loading computer and the officer's judgment come first. If a figure looks wrong, write to hello@captainmunar.com.

captainmunar.com/trim-and-stability-calculator/
