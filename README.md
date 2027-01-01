# TrimStab: draft survey, trim and stability for bulk carriers

**TrimStab**, Windows software for Chief Officers and Masters of bulk carriers. Website and guide: https://captainmunar.com/trimstab/

This repository is the download page: the installers are under **Releases**.

**Newest version: 1.7.0** (January 2027).

<img src="docs/what-it-does.png" width="520" alt="What TrimStab does: draft survey, cargo intake, trimming, arrival drafts, grain stability, GM, list, dock water allowance, air draft and hydrostatics for bulk carriers.">

By John Winsome Munar, Master Mariner. [captainmunar.com](https://captainmunar.com) · [GitHub](https://github.com/Trozovka). TrimStab was called Loadbook before version 1.2.0. Sister app: PassPlan (passage planning and bridge calculations).

Keywords: draft survey software, trim and stability, bulk carrier, hydrostatic table, ship's constant, cargo calculation, grain stability, NCB Form 7, AMSA 226, dock water allowance, air draft, Chief Officer, offline, Windows.

---

## For seafarers

### Download and install

Windows 10 / 11: open **Releases** on the right and take `TrimStab-Setup-1.7.0.exe`. Double-click to install. Windows may show "Windows protected your PC" because the installer is new; press **More info**, then **Run anyway**.

Install it over your old version. Your ships, settings and Pro stay; nothing to enter again. The file `SHA256.txt` next to the installer lets you check the download.

Questions: hello@captainmunar.com

### How to use

1. Install and open TrimStab. It opens with a sample ship, so you can try every tool with a filled example.
2. Add your own ship once from the stability booklet: main details, hydrostatic table, holds, tanks. On the Ship page press Add ship, or add the ship from the blank ship form in Excel. It is saved; Open saved ship switches ship.
3. Open a tool, type the figures, read the result and the working below it.

### What it does

- **Draft survey**, initial, intermediate and final: corrections to the perpendiculars, quarter mean, first and second trim corrections, list correction, density correction, deductibles, constant, cargo figure. Metres or feet and inches, several readings in a swell, several density samples with their mean. Second aft mark and keel plate thickness allowed for. Read back shows every figure in large text for the surveyor. With Pro: intermediate surveys, saved records, Compare with surveyor, each survey printed on its own, and the full report as PDF.
- **Trimming**: final trimming in two holds by tonnage or from a required draft at the midship marks, a third hold already fixed, drafts after each pour; change of draft; target draft for the draft check (with belt error and sag expected).
- **Cargo intake**: cargo to the limiting draft, shared hold by hold.
- **Bunker ROB (Pro)**: fuel and fresh water on board after every port and passage, from your own daily consumption, and the LSMGO needed for the time inside an emission control area. Prints a bunker plan.
- **Arrival drafts**: consumption on passage from the tanks chosen, ballast changes, arrival water density, draft limit.
- **Grain stability**: the calculation guide for NCB Form 7 (with addendum 7-2) and AMSA 226, or the Grain Code; includes the condition of A 10.4, in force 1 January 2026. Without a table of allowable moments: angle of heel and residual area. Worksheet as Excel, printout as PDF, and the figures printed into your own NCB or AMSA form file as a working copy.
- **Stability (GM) (Pro)**: KG, free surface, GM against the IMO minimum, rolling period. **List**: weight or ballast to move across.
- **Dock water allowance, air draft, ballast, ship's constant history, hydrostatics.**
- **Ship in Excel**: save the ship, add a ship from Excel, blank ship form. **Backup and restore.**
- **Unit converter**: metric and long tons, stowage factor (m³/mt and ft³/LT), volume, density.

Free, on the screen: the draft survey (initial and final, the cargo figure and the full working), list, dock water allowance, air draft, hydrostatics and the unit converter; one ship of your own typed by hand, the sample ship, Save this ship to Excel, the blank ship form, and Restore. Pro adds stability (GM), ballast, constant history, trimming, cargo intake, arrival drafts, bunker ROB, grain stability, intermediate surveys, saved survey records, Compare with surveyor, every Print and Save as PDF, Add a ship from Excel, Excel paste of the hydrostatic table and Backup everything.

### What it does not do, on purpose
No shear force, bending moment or hull deflection. Those need the ship's approved strength data and belong to the class-approved loading instrument (SOLAS XII/11, approved per ship with endorsed test conditions). A figure from anything else cannot be defended after an incident, and the responsibility stays with the Master. Same reasoning: no trimming "with deflection", no automatic trim, no loading sequence. TrimStab is an aid to the officer, not a loading instrument.

Design rationale: [Why TrimStab will not draw you a bending moment curve](https://captainmunar.com/why-trimstab-has-no-bending-moment.html).

### Principles

1. **Textbook formulas only.** Barrass & Derrett, *Ship Stability for Masters and Mates*; the UNECE draught survey code; the IMO Intact Stability and Grain Codes. Ship-shaped methods, never box-ship shortcuts.
2. **The ship's booklet first.** TrimStab interpolates every hydrostatic value instead of reading the nearest row.
3. **Stop input mistakes before they become cargo claims.** Port and starboard difference, unusual hog or sag, impossible densities and a negative constant are flagged next to the figure. A pasted hydrostatic table is checked for duplicate drafts, displacement that does not rise, and LCB/LCF signs that cannot both be right. The last check catches a minus sign hidden by a spreadsheet cell format.
4. **Show the working.** Calculated drafts to five decimals; every correction listed so it can be checked line by line against the surveyor's sheet.
5. **Offline at sea.** Everything works without internet. Ship data stays on the computer.
6. **A cross-check.** The class-approved loading computer and the approved booklets remain the official tools.

### New in 1.7.0
- **Draft survey:** a box for each density sample of the dock water; the survey uses the mean. Ballast and bunkers on board go into the deductibles with one press. Times commenced and completed and the surveyor's company on the print.
- **Paste from Excel** reads the hydrostatic table by its headings. What cannot be read for certain is refused, with the line named. Displacement and TPC are compared before Save.
- **Add a ship from the TrimStab ship form** shows what was read before the ship is added.

### New in 1.6.1
- **Trim after a large weight is worked on the whole condition**, with the hydrostatics of the final draft: Cargo intake "For a trim", Trimming "Change of draft" and Arrival drafts.
- Cargo intake waits for every box and names a draft over the limit. Grain in feet and long tons follows the units. Bunker ROB takes the changeover gas oil off the LSMGO on board.

### New in 1.6.0
- **Bunker ROB (Pro).** Fuel and fresh water on board after every port and passage, from your own daily consumption. Inside an emission control area it gives the LSMGO needed.
- **Grain figures printed into your own NCB or AMSA form file (Pro).**
- **Free and Pro sorted anew.** Now part of Pro: Stability (GM), Ballast, Ship's constant history, intermediate surveys, saved survey records, Compare with surveyor, every Print and Save as PDF, Add a ship from Excel. Nothing is lost: what you typed or saved opens again with Pro. With Pro nothing changes.
- Corrections: the keel plate thickness box opens empty; grain KG shown with two decimals at least.

### New in 1.5.0

- **Grain stability (Pro).** The calculation guide for the paper forms: NCB Form 7 with addendum 7-2, AMSA 226, or the Grain Code for another country. Type the figures from your grain loading manual; TrimStab does the arithmetic, shows the working and names the box of the form where each answer goes. It includes the Grain Code condition in force since 1 January 2026 (A 10.4: partly filled in way of the hatch opening, ends untrimmed). Worksheet as Excel, printout as PDF. The official form you fill yourself.
- **Draft survey.** Intermediate surveys. A list correction line, so the printed working adds up on a listed ship. A second set of aft marks. Keel plate thickness for a moulded hydrostatic table. Each survey prints on its own, with every reading and two signature lines.
- **Trimming (Pro).** Final trimming by tonnage or from a required draft at the midship marks, with an optional third hold whose tonnage is already fixed and the drafts after each pour. Change of draft on its own page.
- **New tools.** List, dock water allowance (FWA and DWA), air draft, ballast, ship's constant history, and cargo intake hold by hold (Pro) with the sag you expect.
- **Ship in Excel.** Save the ship to an Excel workbook, add a ship from Excel, blank ship form, ship data as PDF.
- **Hydrostatic table.** LCB and KM may be left empty; a tool that needs them says so.
- **Backup everything (Pro) and Restore.**
- **New version notice.** Once a day at start, with internet, TrimStab tells you when a new version is available and what changed. It sends nothing but the question. Switch in Settings.
- **Move Pro when the old computer is lost.** Type your key on the new computer and a 6-digit code goes to the email you bought with. If the computer clock is set back more than 48 hours, Pro pauses until the date is right.
- New look with Day and Night screens, a sample ship to practise on, and a new program icon.

### New in 1.4.0

- **One computer per key.** To move Pro to a new computer, enter your key on the new computer; TrimStab asks before it moves it. You can do this yourself up to 3 times in 12 months, at least 30 days apart. "Move to another computer" on the old computer (Settings, Licence) still works. Keys bought before this version keep their two computers.
- **12 months offline.** Pro works without internet for 12 months. From 60 days before the end, Settings, Licence shows a quiet reminder to go online once.
- **Lost your key?** A line under the key box opens the website page that sends your key again by email.
- **Printouts carry the licence number, no name.** The foot of the PDF report shows the program, version and licence number only. No name and no email.
- When online, TrimStab checks once a day that the licence is still active. It sends only the key and a scrambled code made from the computer's ID. It never stops your work.

No calculation was changed.

---

## Tests

![TrimStab tests by area](docs/test-report/test-report.svg)

Every calculation in TrimStab is checked by tests: the draft survey, trimming and pours, stability and list, grain, water and drafts, and reading and saving ship data.

**1354 tests: 1353 passed, 0 failed, 1 skipped.** They are run before every release; a release goes out only when none fails. 963 of them hold no ship's data. The other 391 check TrimStab against real ships' tables and surveys, and those data stay private.

The full report gives each textbook worked example with the book's figure and TrimStab's. They can be checked by hand with a calculator: [TEST-REPORT.md](docs/test-report/TEST-REPORT.md)

TrimStab reproduces seven draft surveys from three Chief Officers' own workbooks for two ships to within 0.7 mt of their displacement figures.

## Source code and licence

The source code of TrimStab **up to version 1.3.1** is in this repository (the `app/`, `core/` and `installer/` folders and their history) under the GNU General Public License, version 3. That stays so: you may still read, build, change and share that code under the GPLv3. A changed version must use its own name and its own icon. The name "TrimStab" and the app icon are not part of the licence. The 1.3.1 source works the trim with one set of hydrostatics; do not use it for a whole cargo.

**From version 1.4.0, TrimStab is not open source.** The installers are free to download; the Pro unlock is sold on [captainmunar.com](https://captainmunar.com/trimstab/). The folders here are the 1.3.1 source, not the source of the newest installer.

```
Copyright (c) 2026 John Winsome Munar
```

Third-party parts keep their own licences: the IBM Plex fonts (SIL Open Font License), and the open-source packages listed inside the program (Settings, About, View licenses).
