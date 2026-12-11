# Devices

Every round AMOLED watch on Connect IQ 5 or newer: 51 products.

| Screen | Products | Watches |
|:--|--:|:--|
| 360 x 360 | 2 | Forerunner 265s; Venu 2S |
| 390 x 390 | 19 | Approach S50; Approach S70 42mm; Descent G2; Descent Mk3 43mm / Mk3i 43mm; epix Pro (Gen 2) 42mm; Forerunner 165; Forerunner 165 Music; Forerunner 170; Forerunner 170 Music; Forerunner 570 42mm; Forerunner 70; Instinct 3 AMOLED 45mm; Instinct Crossover AMOLED; MARQ (Gen 2) Athlete / Adventurer / Captain / Golfer / Carbon Edition / Commander - Carbon Edition; MARQ (Gen 2) Aviator; Venu 3S; Venu 4 41mm; vívoactive 5; vívoactive 6 |
| 416 x 416 | 13 | Approach S72 43mm; D2 Air X10; D2 Mach 1; epix (Gen 2) / quatix 7 Sapphire; epix Pro (Gen 2) 47mm / quatix 7 Pro; Forerunner 265; fēnix 8 43mm; fēnix 9 43mm; fēnix 9 Pro 43mm; fēnix E; Instinct 3 AMOLED 50mm; Venu 2; Venu 2 Plus |
| 454 x 454 | 16 | Approach S70 47mm; Approach S72 47mm; D2 Mach 2; D2 Mach 2 Pro; Descent Mk3i 51mm; epix Pro (Gen 2) 51mm / D2 Mach 1 Pro / tactix 7 – AMOLED Edition; Forerunner 570 47mm; Forerunner 965; Forerunner 970; fēnix 8 47mm / 51mm / tactix 8 47mm / 51mm / quatix 8 47mm / 51mm; fēnix 8 Pro 47mm / 51mm / MicroLED / quatix 8 Pro 47mm / 51mm; fēnix 9 47mm / 51mm; fēnix 9 Pro 47mm; MARQ (Gen 3) Athlete / Adventurer / Aviator / Commander / Golfer / Diver; Venu 3; Venu 4 45mm / D2 Air X15 |
| 466 x 466 | 1 | fēnix 9 Pro 51mm |

## Why these

- **AMOLED only, for now.** The distance of a range is its shade of grey, in ten steps. A MIP screen
  has four greys, so the ten bands collapse to two or three
  ([`design/DESIGN.md`](../design/DESIGN.md), section 6.4). MIP comes back if depth can be drawn
  without shades, by line weight or dithering.
- **Round only.** The panorama sits where a round screen is widest. The rectangular Venu Sq 2 and
  Venu X1 would need a layout of their own.
- **Connect IQ 5 or newer**, the lowest version among the products above, is the manifests'
  `minApiLevel`. Every one of them gives a watch face 128 KB of memory and 240,000 instructions a call.

## Changing the list

Edit `manifest.xml`, copy the change to `manifest-premium.xml` and `manifest-dev.xml` (`make
check-manifests`), download the new products' definitions in the SDK manager, and run `make icons` and
`make check-fonts`.
