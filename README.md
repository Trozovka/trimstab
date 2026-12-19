# TrimStab: draft survey, trim and stability for bulk carriers

**TrimStab**, Windows software for Chief Officers and Masters of bulk carriers. Website and guide: https://captainmunar.com/trimstab/

This repository is the download page: the installers are under **Releases**.

**Newest version: 1.4.0** (December 2026).

---

## For seafarers

### Download and install

Windows 10 / 11: open **Releases** on the right and take `TrimStab-Setup-1.4.0.exe`. Double-click to install. Windows may show "Windows protected your PC" because the installer is new; press **More info**, then **Run anyway**.

Install it over your old version. Your ships, settings and Pro stay; nothing to enter again. The file `SHA256.txt` next to the installer lets you check the download.

### New in 1.4.0

- **One computer per key.** To move Pro to a new computer, enter your key on the new computer; TrimStab asks before it moves it. You can do this yourself up to 3 times in 12 months, at least 30 days apart. "Move to another computer" on the old computer (Settings, Licence) still works. Keys bought before this version keep their two computers.
- **12 months offline.** Pro works without internet for 12 months. From 60 days before the end, Settings, Licence shows a quiet reminder to go online once.
- **Lost your key?** A line under the key box opens the website page that sends your key again by email.
- **Printouts carry the licence number, no name.** The foot of the PDF report shows the program, version and licence number only. No name and no email.
- When online, TrimStab checks once a day that the licence is still active. It sends only the key and a scrambled code made from the computer's ID. It never stops your work.

No calculation was changed.

### How to use

1. Install and open TrimStab. Press "Open the sample ship" to try every tool with a filled example.
2. Add your own ship once from the stability booklet: main details, hydrostatic table, holds, tanks. It is saved; the "Saved ships" list switches ship with one click.
3. Open a tool, type the figures, read the result and the working below it.

### What it does

- **Draft survey**, initial and final: corrections to the perpendiculars, quarter mean, first and second trim corrections, density correction, deductibles, constant, cargo figure. Every line of the working is shown for the surveyor.
- **Trimming**: tonnes for each of any two holds to finish at the target trim; final drafts after loading or discharging anywhere; target draft for the draft check (with belt error).
- **Arrival drafts**: consumption on passage from the tanks chosen, ballast changes, arrival water density, draft limit.
- **Stability (GM)**: KG, free surface, GM against the IMO minimum, rolling period.
- **Unit converter**: metric and long tons, stowage factor (m³/mt and ft³/LT), volume, density.

### What it does not do, on purpose
No shear force, bending moment or hull deflection. Those need the ship's approved strength data and belong to the class-approved loading instrument (SOLAS XII/11, approved per ship with endorsed test conditions). A figure from anything else cannot be defended after an incident, and the responsibility stays with the Master. Same reasoning: no trimming "with deflection", no automatic trim, no loading sequence. TrimStab is an aid to the officer, not a loading instrument.

Design rationale: [Why TrimStab will not draw you a bending moment curve](https://captainmunar.com/why-trimstab-has-no-bending-moment.html).

### Principles

1. **Textbook formulas only.** Barrass & Derrett, *Ship Stability for Masters and Mates*; the UNECE draught survey code; the IMO Intact Stability and Grain Codes. Ship-shaped methods, never box-ship shortcuts.
2. **The ship's booklet first.** The officer enters the ship once from the approved stability booklet. TrimStab interpolates every hydrostatic value instead of reading the nearest row.
3. **Stop input mistakes before they become cargo claims.** Port and starboard difference, unusual hog or sag, impossible densities and a negative constant are flagged next to the figure. A pasted hydrostatic table is checked for duplicate drafts, displacement that does not rise, and LCB/LCF signs that cannot both be right. The last check catches a minus sign hidden by a spreadsheet cell format.
4. **Show the working.** Calculated drafts to five decimals; every correction listed so it can be checked line by line against the surveyor's sheet.
5. **Offline at sea.** Everything works without internet. Ship data stays on the computer.
6. **A cross-check.** The class-approved loading computer and the approved booklets remain the official tools.

---

## Source code and licence

The source code of TrimStab **up to version 1.3.1** is in this repository (the `app/`, `core/` and `installer/` folders and their history) under the GNU General Public License, version 3. That stays so: you may still read, build, change and share that code under the GPLv3. A changed version must use its own name and its own icon. The name "TrimStab" and the app icon are not part of the licence.

**From version 1.4.0, TrimStab is not open source.** The installers are free to download; the Pro unlock is sold on [captainmunar.com](https://captainmunar.com/trimstab/). The folders here are the 1.3.1 source, not the source of the newest installer.

```
Copyright (c) 2026 John Winsome Munar
```

Third-party parts keep their own licences: the IBM Plex fonts (SIL Open Font License), and the open-source packages listed inside the program (Settings, About, View licenses).

Free: the draft survey, stability (GM) and the unit converter. Pro adds trimming, arrival drafts, grain forms, Excel paste and the PDF report.

Questions: hello@captainmunar.com

By John Winsome Munar, Master Mariner. [captainmunar.com](https://captainmunar.com) · [GitHub](https://github.com/Trozovka). TrimStab was called Loadbook before version 1.2.0. Sister app: PassPlan (passage planning and bridge calculations).

Keywords: draft survey software, trim and stability, bulk carrier, hydrostatic table, ship's constant, cargo calculation, Chief Officer, offline, Windows.
