# Panorama Time

A Garmin Connect IQ watch face that draws the mountain skyline you would see from where you stand,
facing where the watch's 12 o'clock points. The summit ahead is named, with its height and distance;
the time sits above the panorama and a compass ribbon below it.

**Status:** design stage. There is no watch face code yet.

## Design

| File | What |
|:--|:--|
| [`design/DESIGN.md`](design/DESIGN.md) | the design record: layout, depth shading, peak label, colours, the simulator's skyline model, how reliably summits can be identified, device constraints, terrain data, open questions |
| [`design/demo/panorama.html`](design/demo/panorama.html) | the interactive simulator: open it in a browser, drag the face to turn, pick a location, compare shading modes and screens |

The simulator's terrain is synthetic: a hand-written list of summits modelled as cones, not a real
elevation model. It is good enough to judge the design, not to check what is visible from a place.

## Instructions

[`CLAUDE.md`](CLAUDE.md) has what to settle before building, and how to keep the design and the
simulator in step.
