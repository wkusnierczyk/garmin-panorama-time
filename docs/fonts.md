# Fonts

The design's typefaces are **Ubuntu** (Bold, Medium and Regular) and **Ubuntu Mono** (Regular),
converted to bitmap fonts, one set of sizes per screen.

| Font | Typeface | Draws | Share of the screen |
|:--|:--|:--|--:|
| `Hours` | Ubuntu Bold | the hour | 0.175 |
| `Minutes` | Ubuntu Regular | the colon and the minute | 0.175 |
| `Name` | Ubuntu Medium | the summit's name, and what the face says in its place | 0.062 |
| `Small` | Ubuntu Medium | the date (0.04) and the compass letters (0.042) | 0.041 |
| `Heading` | Ubuntu Mono | the heading | 0.046 |
| `Data` | Ubuntu Mono | the summit's height and distance, the position's age | 0.041 |

The shares are [`design/DESIGN.md`](../design/DESIGN.md)'s, sections 4, 7 and 8. The date and the
compass letters share a font: their sizes differ by less than a pixel on every screen. Each font holds
only the glyphs it draws (`resources/fonts/charsets.json`), and all its digits have one advance.

## Source and licence

The four files in `resources/fonts/` are Google Fonts'
([Ubuntu](https://github.com/google/fonts/tree/main/ufl/ubuntu),
[Ubuntu Mono](https://github.com/google/fonts/tree/main/ufl/ubuntumono)), at the commit the `Makefile`
pins, unchanged. `make font-sources` downloads them again and holds each to its SHA-256.

Copyright 2011 Canonical Ltd. Licensed under the Ubuntu Font Licence 1.0, whose text is beside them,
[`resources/fonts/UFL-Ubuntu.txt`](../resources/fonts/UFL-Ubuntu.txt). Changing a font's format makes a
modified version, which the licence asks to be named after the original with "derivative" and a name of
its own: the bitmaps are *Ubuntu derivative Panorama* and *Ubuntu Mono derivative Panorama*, and are
under the same licence.

The licence asks that every copy of the font carry its copyright notice and the licence, so both editions
do: the *About* page on the watch gives the notice and opens the licence in full. `make licence` writes the
build's copy from the file, and `make check-licence` holds it to the file, and the notice to the
typefaces' own, word for word.

## Sizes

The reference resolution is 416 x 416, the epix Pro (Gen 2) 47 mm's, in
`resources/fonts/resolutions.json`; the others are derived from it.

<!-- fonts.md: start -->
| Element |                 Font                 | round<br/>416x416 | round<br/>360x360 | round<br/>390x390 | round<br/>454x454 | round<br/>466x466 |
| :------ | :----------------------------------- | ----------------: | ----------------: | ----------------: | ----------------: | ----------------: |
| Hours   | UbuntuDerivativePanorama bold        |                73 |                63 |                68 |                80 |                82 |
| Minutes | UbuntuDerivativePanorama regular     |                73 |                63 |                68 |                80 |                82 |
| Name    | UbuntuDerivativePanorama medium      |                26 |                22 |                24 |                28 |                29 |
| Small   | UbuntuDerivativePanorama medium      |                17 |                15 |                16 |                19 |                19 |
| Heading | UbuntuMonoDerivativePanorama regular |                19 |                16 |                18 |                21 |                21 |
| Data    | UbuntuMonoDerivativePanorama regular |                17 |                15 |                16 |                19 |                19 |
<!-- fonts.md: end -->

## Regenerating

```sh
make fonts         # the bitmaps, fonts.md, the hashes and the table above
make check-fonts   # that they all agree; no SDK and no font tools needed
```

`make fonts` needs two tools on `PATH`: [`ttf2bmp`](https://github.com/wkusnierczyk/ttf2bmp), whose
releases carry a binary, and [`garmin-font-scaler`](https://github.com/wkusnierczyk/garmin-font-scaler),
installed with `pip` from its tag.
