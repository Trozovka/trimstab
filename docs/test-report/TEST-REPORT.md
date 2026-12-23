# TrimStab 1.6.0: tests

Run 2026-12-23 (UTC), commit d44364f.

**1050 tests: 1049 passed, 0 failed, 1 skipped.** They are run before every release; a release goes out only when none fails. 717 of them hold no ship's data. The other 333 check TrimStab against real ships' tables and surveys, and those data stay private.

TrimStab's source is not published, so the tests cannot be run outside. What can be checked by anyone: the textbook worked examples below, each with the book's figure and TrimStab's, by hand with a calculator.

![TrimStab tests by area](test-report.svg)

| Area | Tests | Passed | Failed | Skipped | No ship's data | Real ships' data |
|---|---:|---:|---:|---:|---:|---:|
| Draft survey | 242 | 242 | 0 | 0 | 52 | 190 |
| Trim and pours | 70 | 70 | 0 | 0 | 47 | 23 |
| Stability and list | 14 | 14 | 0 | 0 | 7 | 7 |
| Grain | 226 | 226 | 0 | 0 | 223 | 3 |
| Water and drafts | 35 | 35 | 0 | 0 | 32 | 3 |
| Ship data and Excel | 131 | 131 | 0 | 0 | 68 | 63 |
| Screens and printouts | 332 | 331 | 0 | 1 | 288 | 44 |
| **All** | **1050** | **1049** | **0** | **1** | **717** | **333** |

## Worked examples reproduced

Published worked examples, worked again by TrimStab. Every TrimStab figure below is worked out again by the program each time the tests run, so this table cannot drift from the program. Take the book, the example named and a calculator, and compare.

| Source | What | Book | TrimStab | Difference |
|---|---|---:|---:|---:|
| Barrass & Derrett, Ship Stability for Masters and Mates, ch. 30, worked example 1 | Total corrected volumetric heeling moment (the book rounds each space to the whole m4) | 7,133 m4 | 7,132.64 m4 | -0.36 |
| Barrass & Derrett, ch. 30, worked example 1 | Grain heeling moment (volumetric / stowage factor 1.65) | 4,323 mt-m | 4,322.8 mt-m | -0.2 |
| Barrass & Derrett, ch. 30, worked example 1 | Approximate angle of heel (over 12 degrees: does not comply) | 13.04 deg | 13.04 deg | 0 |
| Barrass & Derrett, ch. 30, worked example 2 | Total corrected volumetric heeling moment (the book rounds each space to the whole m4) | 6,016 m4 | 6,016.34 m4 | +0.34 |
| Barrass & Derrett, ch. 30, worked example 2 | Approximate angle of heel (complies) | 11.0 deg | 11.00 deg | 0 |
| Barrass & Derrett, ch. 30, worked example 3 | Total corrected volumetric heeling moment (the book cuts each space down to the whole m4) | 5,468 m4 | 5,469.02 m4 | +1.02 |
| Barrass & Derrett, ch. 30, worked example 3 | Grain heeling arm at 0 degrees | 0.25 m | 0.250 m | 0 |
| Barrass & Derrett, ch. 30, worked example 3 | Grain heeling arm at 40 degrees (0.8 x arm at 0) | 0.2 m | 0.200 m | 0 |
| Barrass & Derrett, ch. 5, example 3 | Change of draft, FWA 150 mm, dock water 1.010 to salt water | 90 mm | 90.0 mm | 0 |
| Barrass & Derrett, ch. 53, draft survey | Mean of means draft, (A + 6 x M + F) / 8 | 8.787 m | 8.787 m | 0 |
| Barrass & Derrett, ch. 53, draft survey | Fresh water allowance, 17 662 t / (4 x 25.86) (the book's text says 17 622 t; its formula and result use 17 662 t) | 171 mm | 171 mm | 0 |
| Barrass & Derrett, ch. 53, draft survey | Draft corrected from water of 1.019 to salt water | 8.745 m | 8.745 m | 0 |

## Tests on real ships' data

TrimStab reproduces seven draft surveys from three Chief Officers' own workbooks for two ships to within 0.7 mt of their displacement figures, reading each ship's own hydrostatic table. 178 figures were compared one by one; given the same table figures as a sheet, TrimStab gets the same answers. Where a sheet and the textbook differ, TrimStab follows the textbook (Barrass & Derrett; the UNECE draught survey code). These tests, and the ships' data, stay private.
