# TrimStab: draft survey, trim and stability for bulk carriers

**TrimStab**, open-source Windows software (Android coming) for Chief Officers and Masters of bulk carriers. Website and guide: https://captainmunar.com/trimstab/

---

## For seafarers

### Download

Windows 10 / 11: see **Releases** on the right, file `TrimStab-Setup-x.y.z.exe`. Double-click to install. Windows may show "Windows protected your PC" because the installer is new; press **More info**, then **Run anyway**.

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

### Principles

1. **Textbook formulas only.** Barrass & Derrett, *Ship Stability for Masters and Mates*; the UNECE draught survey code; the IMO Intact Stability and Grain Codes. Ship-shaped methods, never box-ship shortcuts.
2. **The ship's booklet first.** The officer enters the ship once from the approved stability booklet. TrimStab interpolates every hydrostatic value instead of reading the nearest row.
3. **Stop input mistakes before they become cargo claims.** Port and starboard difference, unusual hog or sag, impossible densities and a negative constant are flagged next to the figure. A pasted hydrostatic table is checked for duplicate drafts, displacement that does not rise, and LCB/LCF signs that cannot both be right. The last check catches a minus sign hidden by a spreadsheet cell format.
4. **Show the working.** Calculated drafts to five decimals; every correction listed so it can be checked line by line against the surveyor's sheet.
5. **Offline at sea.** Everything works without internet. Ship data stays on the computer.
6. **A cross-check.** The class-approved loading computer and the approved booklets remain the official tools.

---

## For developers

The whole source code of the app is in this repository: `core/` holds the calculations (pure Dart, no user interface) and `app/` holds the Flutter app. The installers are under **Releases**.

```bash
cd core && dart pub get && dart test      # the calculations
cd ../app && flutter pub get && flutter test
flutter build windows                     # or: flutter build apk
```

Some of my tests compare the results with survey workbooks and passage plans from real ships. Those tests and their data files are ships' own documents, so they are not in this repository. The tests here run on their own.

The licence server is not part of this repository.

- **Built with** Flutter (Dart) for Windows and Android from one code base. The calculations are a separate pure-Dart package with no user interface in it, so every formula is tested on its own.
- **Tests:** more than 230 automated tests. The draft survey, trimming and stability results are checked against three real surveys from the author's own ships, a Supramax and a Capesize.
- **Hydrostatic table checks:** duplicate drafts and non-rising displacement are refused; LCB and LCF are checked against each other by integration (LCB x displacement must equal the running sum of LCF x each slice of displacement), which finds a lost minus sign.
- **Interpolation** is linear between table rows; the second trim correction uses MCTC 0.5 m above and below the quarter mean.
- **Licences** are signed tokens (Ed25519) checked offline; the app needs internet once to activate.
- **Open-source parts by the same author:** [seafarer-route](https://github.com/Trozovka/seafarer-route) (sea route finder, Rust) and [seafarer-ais](https://github.com/Trozovka/seafarer-ais) (AIS decoder, Rust).

---

## Licence

Free: the draft survey, stability (GM) and the unit converter. The Pro unlock (USD 20, one payment, on [captainmunar.com](https://captainmunar.com/trimstab/)) adds trimming, arrival drafts, grain forms and Excel paste.

The code is under the GNU General Public License, version 3. See [LICENSE](LICENSE) for the full text.

```
Copyright (c) 2026 John Winsome Munar
```

In plain words: you may read, build, change and share this code. If you pass on or publish a changed version,
you must publish your source code under the same licence and keep the copyright notice above.

**Name and icon.** The licence covers the code. The name "TrimStab" and the app icon are not part of it.
A changed version must use its own name and its own icon, so users can tell it from the original.

Third-party parts keep their own licences: the IBM Plex fonts (SIL Open Font License, `app/assets/fonts/OFL.txt`).

By John Winsome Munar, Master Mariner. [captainmunar.com](https://captainmunar.com) · [GitHub](https://github.com/Trozovka). TrimStab was called Loadbook before version 1.2.0. Sister app: PassPlan (passage planning and bridge calculations).

Keywords: draft survey software, trim and stability, bulk carrier, hydrostatic table, ship's constant, cargo calculation, Chief Officer, offline, Windows, Android, Flutter, open source, GPLv3.
