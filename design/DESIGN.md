# Panorama Time. Design

Status: In development  
Version: 0.4  
Date: 2026-12-11  
Owner: Wacek  
Platform: Garmin Connect IQ watch face, Monkey C  
Reference simulator: [`design/demo/panorama.html`](demo/panorama.html), published at https://claude.ai/artifact/9nkvfKLi2JgmpL6H58eN4n

"Panorama Time" is the working name (the simulator was first called "Skyline"). This document records
the design as far as it has got: what the simulator draws, why, and what is still open. The
simulator is the behavioural reference; **the values here are authoritative**, and where this
document is silent, match the simulator.

## Contents

1. [Overview](#1-overview)
2. [Units and geometry](#2-units-and-geometry)
3. [Layout](#3-layout)
4. [Time and date](#4-time-and-date)
5. [Panorama](#5-panorama)
6. [Depth shading](#6-depth-shading)
7. [Peak label](#7-peak-label)
8. [Compass ribbon](#8-compass-ribbon)
9. [Colours](#9-colours)
10. [Skyline model in the simulator](#10-skyline-model-in-the-simulator)
11. [Peak identification. How reliable it can be](#11-peak-identification-how-reliable-it-can-be)
12. [Device constraints](#12-device-constraints)
13. [Terrain data for the real face](#13-terrain-data-for-the-real-face)
14. [Simulator controls and candidate settings](#14-simulator-controls-and-candidate-settings)
15. [Open questions](#15-open-questions)
16. [Decisions and rationale](#16-decisions-and-rationale)
17. [Appendix A. Fixed values](#17-appendix-a-fixed-values)

## 1. Overview

A watch face that draws the mountain skyline you would see from where you stand, facing where the
watch's 12 o'clock points. The summit nearest the centre line is named, with its height and
distance. The time sits above the panorama, a compass ribbon below it.

A peakfinder **app** is the likely second step (§11, §12): an app can refresh faster, keep GPS on,
and be aimed like a sight. The face comes first.

Simulated displays: round 454 px and 416 px AMOLED (epix 2 Pro 51 mm and 47 mm), round 280 px MIP
with 64 colours (fenix 7X). AMOLED is the target; MIP only where it works (§6.4).

## 2. Units and geometry

- Every size and position is a fraction of the screen diameter S: `px = f × S`. Pixel values quoted
  are at S = 454.
- Horizontal scale of the panorama: `ppd = S / FOV` pixels per degree of azimuth. FOV default 70°.
- An azimuth θ maps to `x = S/2 + (θ − heading) × ppd`.
- Elevation angles map to y by the vertical scale (§5.2).

## 3. Layout

| Element | Position (fraction of S) |
|:--|:--|
| Time | baseline 0.27, font 0.175 |
| Date | baseline 0.335 |
| Peak name | baseline 0.432 |
| Peak data line | baseline 0.48 |
| Panorama top (auto-fit) | 0.505; nothing drawn above 0.47 |
| Horizon line | 0.715 |
| Compass ticks | from 0.727 (horizon + 0.012), down to 0.03 long |
| Compass letters | baseline 0.808 |
| Heading readout | baseline 0.878 |
| Age of an old position | baseline 0.925 |

The panorama band sits where the round screen is widest (half-width at y = 0.715 is 0.458 S), so
almost the full diameter shows terrain.

## 4. Time and date

- **Time**: `HH:MM`, 24-hour, zero-padded. Hours Ubuntu Bold (700), minutes Ubuntu Regular (400),
  both 0.175 S.
- **Fixed digit cells**: each digit is centred in a cell as wide as the widest digit of its weight,
  so nothing moves as the minutes change (owner's standing rule: no digit jitter). The colon gets
  a cell 1.15 × its own width and is raised by 0.05 × the font size.
- Colours: hours #FFFFFF, colon #58626D, minutes #A3B9CF (the mid-distance ridge colour, tying the
  time to the panorama).
- **Date**: `THU 12 NOV`, Ubuntu Medium 0.04 S, #7C8792, letter spacing 0.004 S, centred.
- **12-hour time**, when the watch is set to it: 01 to 12, zero-padded too, so that nothing moves at
  ten o'clock, and no AM or PM. A working answer, to confirm (§15).

## 5. Panorama

### 5.1 Window

- The face shows the azimuths `heading ± FOV/2`. Heading is the direction of 12 o'clock.
- FOV is 70° by default (simulator range 30° to 120°).

### 5.2 Vertical scale

Real panoramas are flat. From Zumikon the Glarus Alps rise about 3° above eye level, which would be
about 20 px at true scale. The height is stretched:

- **Auto-fit (default)**: the highest point of the skyline over the **full 360°** reaches y = 0.505 S,
  the lowest sits on the horizon line. The two are taken as at least 1° apart, for a place so high that
  nothing rises above the plain's horizon. Fitting over 360° keeps the scale constant as the heading
  changes, so the terrain does not swell or shrink while turning. The stretch this gives (vertical
  px per degree ÷ horizontal px per degree) was ×4.8 from Zumikon and ×3.5 from Rigi Kulm.
- **Manual**: the stretch set directly, ×1 to ×10 of the horizontal scale.
- Terrain is clipped at y = 0.47 S whatever the scale, so it never reaches the label.
- The horizon line (y = 0.715 S) is the lowest skyline angle over the full 360° minus 0.05°, not
  eye level.

### 5.3 Other summits

Visible named summits of tier 1 or 2 (§10.1) inside the window, other than the labelled one, are
marked with a dot: radius 0.0045 S, #7C8792, 0.016 S above the summit. A user toggle, on by default.

## 6. Depth shading

### 6.1 Bands

The terrain is split into 10 distance bands, drawn back to front so nearer terrain hides farther
terrain:

`0–6, 6–12, 12–20, 20–30, 30–45, 45–65, 65–90, 90–125, 125–170, 170+ km`

A terrain feature belongs to the band of its summit's distance. Each band is drawn as a filled
polygon from its ridge down to the horizon line, then its ridge as a line. The band's
representative distance is the geometric mean of its bounds (lower bound at least 3 km, upper at
most 220 km).

### 6.2 Aerial perspective

Each band's colour is blended from a near colour to a far colour by

`t = 1 − e^(−d / L)`

where d is the band's representative distance and L the **haze distance** (default 50 km, simulator
range 15 to 200 km). This is the Beer–Lambert form of atmospheric extinction: a short L is a hazy
day, a long one a clear föhn day.

Two directions:

| Mode | Near | Far | Reads as |
|:--|:--|:--|:--|
| **Daylight haze (default)** | dark fill, dim line | pale fill, bright line | distant ranges paler toward a bright sky; the distant Alps are the brightest thing, near hills recede as dark shapes |
| Night | bright | dark | distant ranges fade into the black sky; the nearest hill becomes the brightest thing and pulls the eye away from the Alps |

Daylight is the default because it puts the visual weight on the distant Alps, which are the point
of the face.

### 6.3 Lines and snow

- Ridge line width: `max(1 px, w × S × (1.25 − 0.5 t))`, with w = 0.0026 for filled layers and
  0.0034 for ridge lines only. Near ridges are drawn thicker.
- A ridge segment whose terrain is above **2600 m** is drawn in the band's snow colour.
- **Ridge lines only** (a user option): bands filled black to keep the occlusion, ridges drawn
  without fill. Far less lit area on AMOLED; the likely basis for always-on mode.

### 6.4 MIP

The 64-colour palette has only four greys (00, 55, AA, FF). Terrain colours snap to that grey ramp
(by the mean of the channels), never to a tinted colour, so the 10 bands collapse to about two or
three visible layers. On MIP, depth would have to come from line weight or dithering instead (§15).
Everything else snaps each channel to 00, 55, AA or FF.

## 7. Peak label

### 7.1 Which summit

Among the visible named summits (§10.2):

1. Tier 1 and 2 summits within ±0.09 × FOV of the heading (±6.3° at 70°), scored
   `|Δ| + (tier − 1) × 1°`; lowest score wins.
2. Otherwise any tier within ±0.25 × FOV, scored `|Δ| + (tier − 1) × 1.5°`.
3. Otherwise no label.

This rule is v0.1 and **knowingly too confident**: §11 shows the heading error is usually larger than
the gap between neighbouring summits. Replacing it is the first open question (§15).

### 7.2 Drawing

- Name: Ubuntu Medium 0.062 S, #FFFFFF, baseline 0.432 S.
- Data line: `2717 m · 53 km`, Ubuntu Mono 0.041 S, amber #FFB020, baseline 0.48 S. Distance with one
  decimal under 10 km, whole kilometres above.
- Both centred on the summit's x, clamped so the wider of the two lines stays 0.03 S inside the
  bezel at y = 0.39 S.
- Leader: dashed (dash 0.005 S, gap 0.008 S, width 0.003 S, #6E7882) from 0.02 S below the data line
  to 0.022 S above the summit; drawn only when there is room.
- Summit marker: amber dot, radius 0.0095 S, black keyline 0.0035 S.

## 8. Compass ribbon

- Ticks every 5° inside the window, from horizon + 0.012 S: 0.011 S long (5°), 0.02 S (10°),
  0.03 S (every 45°); width 0.0033 S; #4A5058, the 45° ticks #8A939C.
- Letters at every 45° (N, NE, E, ...): Ubuntu Medium 0.042 S, baseline 0.808 S, #8A939C, N in
  #FF5A4E.
- Centre caret: a white triangle pointing up, apex at horizon + 0.006 S, base at horizon + 0.034 S,
  half-width 0.016 S, black keyline.
- Heading readout: 16-point name and three-digit degrees, `SSE 150°`, Ubuntu Mono 0.046 S, #C9D3DC,
  baseline 0.878 S.

## 9. Colours

| Use | Colour |
|:--|:--|
| Background | #000000 |
| Hours | #FFFFFF |
| Minutes | #A3B9CF |
| Colon | #58626D |
| Date | #7C8792 |
| Peak name | #FFFFFF |
| Peak data, summit marker | #FFB020 |
| Leader | #6E7882 |
| Other summit dots | #7C8792 |
| Horizon line | #2A3038 |
| Compass ticks | #4A5058, 45° #8A939C |
| Compass letters | #8A939C, N #FF5A4E |
| Heading readout | #C9D3DC, #7C8792 without a heading |
| Age of an old position | #7C8792 |

Terrain palettes, interpolated by t (§6.2), RGB:

| Mode | Fill near → far | Line near → far | Snow near → far |
|:--|:--|:--|:--|
| Daylight | 16,21,26 → 104,124,146 | 70,82,94 → 205,218,232 | 255,255,255 → 236,243,250 |
| Night | 66,78,92 → 10,13,17 | 205,218,232 → 52,64,78 | 255,255,255 → 110,124,140 |

## 10. Skyline model in the simulator

**The simulator's terrain is synthetic.** It is good enough to judge the layout and shading, not to
check what is really visible from a place.

### 10.1 Peak list

About 80 named summits around Zürich, the Glarus, Central and Bernese Alps, the Alpstein, the Jura
and the Black Forest, as `[name, lat, lon, elevation, tier]`. Tier 1 = major, 2 = notable,
3 = local hill. **Coordinates and heights were written from general knowledge and have not been
checked against a map**; heights of well-known summits are probably right, some coordinates may be
off by a kilometre or more.

### 10.2 Terrain and visibility

- Plain at 450 m (the Swiss Plateau floor).
- Each summit is a cone: slope 0.5 above 2500 m, 0.4 above 1500 m, 0.13 below. Summits under 1500 m
  are rounded domes instead: `h = 450 + (H − 450) × (1 − (x/r)²)^1.5`.
- Summits above 1400 m get 3 or 4 sub-summits (fixed per summit by a seeded random generator, 0.5 to
  2.3 km away, 100 to 550 m lower) so ranges have ridges rather than single spikes. **The ridge
  between summits is made up.**
- For every 0.1° of azimuth, the highest elevation angle along that direction wins, with the
  terrain lowered by earth curvature and refraction: `drop = a² / (2 R_eff)`,
  `R_eff = R / (1 − k)`, k = 0.13.
- A cone's contribution is taken at its point of closest approach to the ray, which is where the
  maximum angle lies for slopes much steeper than the viewing angle.
- **The eye is never below the model's ground**, the highest cone or dome the place stands on. The
  cones' feet fill the valleys (Glarus, at 480 m, is under one that is 1319 m high there), and from inside a cone its slopes stand
  up like walls all round. A valley's view is therefore drawn from higher up than it is.
- Summits closer than 300 m or farther than 260 km are ignored.
- A summit is **visible**, and can be labelled, if its own elevation angle is within 0.03° of the
  skyline at its bearing (nothing in front is higher).

### 10.3 Accuracy

| Part | Accuracy |
|:--|:--|
| Bearing to each named summit | about 1 to 2°, if its coordinates are right |
| Elevation angle of each summit | roughly right |
| Which summits are hidden | unreliable: depends on the invented cone shapes and the missing terrain |
| Ridge line between summits | invented |
| Nearby terrain (the hills around the viewer) | mostly missing; only a few named local hills |

## 11. Peak identification. How reliable it can be

The geometry is a solved problem: with a real elevation model (§13), the skyline and the visibility
of summits come out within about 0.1°, as PeakFinder shows. Position error does not matter: 50 m at
20 km is 0.14°. A **stale** position (last fix hours ago, in another valley) does, and so does
foreground the model does not have (buildings, trees).

**Heading is the weak link:**

- **Compass error**: a few degrees when calibrated, much worse when not, plus the magnetic-to-true
  correction (about 3° east around Zürich).
- **Wrist yaw**: 12 o'clock points across the forearm, not where the eyes look. Depending on how the
  arm is held, it is 10 to 30° off the line of sight. This alone exceeds the next point.
- **Summits are close together**: from Zumikon, the median gap between neighbouring visible named
  summits (tier 1 and 2, beyond 15 km) is **1.8°**, and 34 of 49 gaps are under 3°. From Rigi Kulm
  the median is 3.2°. (Measured on the simulator's peak list.)

So the face can reliably show **which range** you are facing; naming **the single summit** ahead
from the compass alone will often name its neighbour. Options for the face (to decide, §15):

- Name a single summit only when no other named summit lies within the heading uncertainty (about
  ±5°); otherwise name the massif, or two summits.
- Several small labels along the ridge instead of one tag: the user matches the drawn shape to the
  real one by eye, which tolerates a heading offset; a single label does not.
- Hysteresis, so the label does not flicker between neighbours as the compass wobbles.

An **app** removes the wrist-yaw error: the arm is held out and 12 o'clock aimed at the summit, like
a gun sight. It can also keep GPS on and let the user nudge the drawing into alignment. The face is
the ambient view; the app is for identification.

## 12. Device constraints

The expectations below were written before building. What the SDK's documentation settles, and what
still needs a watch, follows in §12.1.

| Topic | Expectation | Consequence |
|:--|:--|:--|
| Refresh | a watch face redraws at most once a second for a few seconds after a wrist gesture, once a minute otherwise | on the watch the panorama is a snapshot of the heading when the wrist was raised, not a smooth pan; the simulator's "1 Hz refresh" shows it |
| Heading | readable from a watch face, but possibly stale or unavailable in low-power mode | if unusable, a glance or widget rotates live, or the face shows a fixed direction |
| Position | a watch face cannot start GPS; it reads the last known position | detect a stale fix and say so rather than draw the wrong valley |
| Background data | a background service can fetch data periodically (at most every 5 minutes), with a small size limit (about 8 KB, as noted for Dayline) | constrains the skyline payload (§13) |
| Always-on (AMOLED) | at most 10% of pixels lit, no pixel lit for more than 3 minutes | ridge lines only, with a mask against burn-in (§12.2) |

### 12.1 What a watch face may read

Documented in SDK 9.3.0:

- **Heading**: only `Activity.getActivityInfo().currentHeading`, in radians from true north, which
  may be empty. `Toybox.Sensor` is closed to watch faces.
- **Position**: `Position.getInfo()`, with the `Positioning` permission, gives the last known one
  with its time. `enableLocationEvents()`, which would start GPS, is for apps and widgets.
- **Network**: `Communications` needs the `Background` permission in a watch face.
- **Timers** end a watch face when started in low power, so the face uses none.

To measure on a watch: whether the heading is filled in on a face and how fresh it is when the wrist
comes up, the same in always-on, and how old the position gets in a day without an activity.

### 12.2 Always-on

- The time, the date and the **ridge lines** alone, 2 px thick; the bands are black and only hide what
  is behind them. No label, dots, compass or horizon line: they would show a heading long gone.
- The ridges keep the heading from when the face was last awake.
- **Every other pixel is black**, in a checkerboard, and the other half the next minute. So no pixel is
  lit two minutes running, where three are allowed, and only half of what is drawn is lit. Measured
  in the Connect IQ simulator from Zumikon, 416 px: 3.7% of the pixels lit, 2.4% of the luminance.
- Nothing at all is drawn while the display is off.

### 12.3 When the watch does not know

| What is missing | What the face shows |
|:--|:--|
| Heading | the direction of the highest of the skyline, without the caret, the readout in #7C8792 |
| Position, and none kept from before | `No position`, `needs a GPS fix` in the label's place; the compass still works |
| Any known summit within 260 km | `No summits`, `none known here` |
| A fresh position: 6 hours old or more | all of it, and `position 14 h old` (from 48 hours on in days, `position 3 d old`) |
| The position's time | all of it, and `position age unknown` |

The face keeps the last position it was given, since the watch can forget it.

### 12.4 Working out the skyline on the watch

A watch face may run 240,000 instructions in one call, and the skyline of §10.2 takes two to three
million. So the face works it out in slices, one an update while awake, and asks for the next update at
once: about a second in the simulator for the first skyline, three for one that replaces another. Until
then it draws the old one, or none.

- Directions are 0.5° apart rather than 0.1°, and each cone's top goes into the nearest of them, so
  that no summit is cut off between two.
- A new skyline is worked out when the position is more than 1 km from the old one's, or its height more
  than 100 m; one that has been started is finished first.
- **The height is the position's own**, from the same fix. The barometer's is the height now: with a fix
  from a summit, read in the valley, it would put the eye inside the mountain. Without a height, the
  model's ground.
- The unit tests hold the result to the simulator's, from Zumikon, Rigi Kulm, Säntis and Glarus.

## 13. Terrain data for the real face

Two paths:

1. **On the watch, the simulator's model** (built, §12.4): an embedded peak list and the cone model, computed once
   per location change (about 100 summits × 720 directions: cheap). Approximate, works offline.
   **Not for release**: its summits are unchecked and its ridges made up (§10.3).
2. **Off the watch, a real elevation model (preferred)**: a service computes the 360° skyline from a
   DEM and returns it to the face's background service when the watch has moved more than about
   1 km.
   - DEM: Copernicus GLO-30 (30 m, free, Europe-wide) or swisstopo swissALTI3D (finer, Switzerland
     only). Summit names from OpenStreetMap `natural=peak`.
   - Method: for each direction, step along the ray through the DEM, apply the curvature and
     refraction drop, keep the highest angle per distance band, and record which named summits
     are visible.
   - **Payload budget**: one byte per angle at 0.5° is 720 bytes per band. Ten bands is about 7.2 KB
     before the summit list, too close to the background limit. Options: fewer bands on the watch
     (4 or 5), 1° resolution for the far bands, or deltas between neighbouring directions.

The same script that computes the skyline for the service can feed real skylines into the simulator
(§15).

## 14. Simulator controls and candidate settings

| Control | Values | Default | Candidate user setting? |
|:--|:--|:--|:--|
| Location preset, custom lat, lon, eye height | Zürich-area viewpoints, Rigi, Pilatus, Säntis | Zumikon | no (simulation only) |
| Heading | 0 to 360°, drag, arrow keys, "Turn slowly" | 150° | no |
| Field of view | 30 to 120° | 70° | yes |
| Vertical scale | auto-fit, or ×1 to ×10 | auto-fit | maybe |
| Depth shading | daylight haze, night | daylight haze | maybe (or by time of day) |
| Layers | filled, ridge lines only | filled | yes |
| Always-on | on, off | off | no (simulation only) |
| 12-hour time | on, off | off | no (the watch's own setting) |
| Watch knows | position and heading, an old position, no heading, no position | all | no (simulation only) |
| Haze distance | 15 to 200 km | 50 km | maybe |
| Other summits as dots | on, off | on | yes |
| 1 Hz refresh | on, off | off | no (simulation only) |
| Screen | 454 AMOLED, 416 AMOLED, 280 MIP | 454 | no |

### 14.1 Settings

What the candidates above became (a working answer, §15). Premium's, in the phone's settings and in the
watch's own menu alike; Lite is fixed at the defaults, and shows the same rows marked `· Premium`.

| Setting | Name | Values | Default |
|:--|:--|:--|:--|
| `view` | Field of view | 40°, 55°, 70°, 90°, 120° | 70° |
| `layers` | Mountains | Filled, Ridge lines | Filled |
| `shading` | Distance | Paler far away, Darker far away | Paler far away |
| `haze` | Haze | 15 km, 30 km, 50 km, 100 km, 200 km | 50 km |
| `dots` | Other summits | Off, On | On |

*Distance* is §6.2's daylight haze or night, and *Haze* its haze distance.

The vertical scale stays auto-fit. *About*, the menu's last row in both editions, has the version, the
commit it was built from, a warning not to navigate by the mountains, and the typefaces' credit and licence.

## 15. Open questions

| Item | Status | Notes |
|:--|:--|:--|
| Label rule | Open, first | replace §7.1 with a confidence rule, several labels, or both; add compass-error and wrist-yaw sliders to the simulator to see when the label goes wrong |
| Real terrain in the simulator | Open | compute real skylines from a DEM for the presets (needs network access to the DEM, e.g. run from Claude Code locally) and embed them |
| Heading and position on the watch | Spike, on the watch | §12.1; decides whether the face shows the heading's view at all, or a fixed one |
| Skyline service | Open | where it runs, the payload format (§13) |
| Always-on mode | Working answer | §12.2; to confirm on the watch, worn for a day |
| MIP | Open | grey ramp collapses depth; line weight or dithering. AMOLED only until then |
| 12-hour time | Working answer | §4: zero-padded, no AM or PM |
| Lite and Premium | Working answer | §14.1: one face, its settings Premium's |
| An old position | Working answer | §12.3: said from 6 hours on, and the skyline still drawn |
| No heading | Working answer | §12.3: the highest of the skyline; or a direction the wearer sets? |
| Day and night | Open | switch shading by sunrise and sunset? |
| Peakfinder app | Later | §11 |

## 16. Decisions and rationale

| Decision | Reason |
|:--|:--|
| Start with a face, app later | the owner's choice; the face is the ambient view, the app the identification tool |
| Panorama band low on the face, at its widest | the terrain gets almost the full diameter |
| Vertical scale fitted over the full 360° | the scale does not change while turning |
| Height stretched (×3.5 to ×5 typical) | true-scale Alps are a 20 px sliver |
| Distance bands drawn back to front | nearer terrain hides farther, as in reality |
| Aerial perspective by `1 − e^(−d/L)` | the physical form of haze; one parameter |
| Daylight haze by default | puts the weight on the distant Alps |
| Snow above 2600 m | the high Alps read as high at a glance |
| Fixed digit cells | no digit jitter (owner's standing rule) |
| Always-on through a checkerboard | the time's strokes are too thick to shift clear of themselves; a mask needs no second set of fonts |
| An old position is said, not hidden | the skyline is right if the wearer has not moved, and only they know |
| MIP terrain snaps to greys | snapping each channel turned dark blue-greys into navy |
| The label names the summit, its height and distance | height alone does not say whether it is the near or the far one |

## 17. Appendix A. Fixed values

As used by the simulator v0.4. Sizes and positions in fractions of S.

```json
{
  "time": {"font": "Ubuntu", "hoursWeight": 700, "minutesWeight": 400, "size": 0.175, "baseline": 0.27,
           "digitCells": true, "colonCell": 1.15, "colonRaise": 0.05},
  "date": {"font": "Ubuntu", "weight": 500, "size": 0.04, "baseline": 0.335, "letterSpacing": 0.004},
  "panorama": {"fovDefault": 70, "horizonY": 0.715, "autoFitTopY": 0.505, "clipTopY": 0.47,
               "fitOver": "360 degrees", "horizonAngle": "min skyline - 0.05 deg"},
  "bands": {"edgesKm": [0, 6, 12, 20, 30, 45, 65, 90, 125, 170], "representative": "geometric mean, clamped 3..220 km",
            "haze": "t = 1 - exp(-d / L)", "hazeDefaultKm": 50, "snowM": 2600,
            "lineWidth": {"filled": 0.0026, "lines": 0.0034, "byDistance": "1.25 - 0.5 t"}},
  "label": {"nameSize": 0.062, "nameBaseline": 0.432, "dataSize": 0.041, "dataBaseline": 0.48,
            "window": 0.09, "wideWindow": 0.25, "tierPenaltyDeg": [1.0, 1.5],
            "markerRadius": 0.0095, "bezelMargin": 0.03},
  "compass": {"tickStart": 0.012, "tickLen": [0.011, 0.02, 0.03], "tickWidth": 0.0033,
              "letterSize": 0.042, "letterBaseline": 0.808, "readoutSize": 0.046, "readoutBaseline": 0.878},
  "dots": {"radius": 0.0045, "offset": 0.016},
  "alwaysOn": {"ridgeLinePx": 2, "mask": "checkerboard, swapped every minute"},
  "position": {"oldAfterHours": 6, "ageBaseline": 0.925, "ageSize": 0.041, "newSkylineAfterM": [1000, 100]},
  "model": {"plainM": 450, "refraction": 0.13, "azimuthStepDeg": 0.1, "rangeM": [300, 260000],
            "slope": {"above2500": 0.5, "above1500": 0.4, "below": 0.13}, "domeBelowM": 1500,
            "visibilityToleranceDeg": 0.03}
}
```
