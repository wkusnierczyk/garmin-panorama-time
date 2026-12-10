# Panorama Time

A Garmin Connect IQ watch face that draws the mountain skyline seen from the current position, facing
where 12 o'clock points, with the summit ahead named. Only what is specific to this face is here; the
family's rules are in the playbook (`~/dev/garmin/playbook`, wkusnierczyk/garmin-playbook).

## State

Design stage. No Connect IQ code yet. The design is `design/DESIGN.md` (authoritative values) and
the simulator is `design/demo/panorama.html` (behavioural reference where the document is silent).

## Working on the design

- Change the simulator and `design/DESIGN.md` in the same commit; bump the version in both.
- Publish the simulator with the Artifact tool, republishing the same artifact so the link stays the
  same (`reference/mocks.md` in the playbook). Current: https://claude.ai/artifact/9nkvfKLi2JgmpL6H58eN4n
- **The simulator's terrain is synthetic** (`DESIGN.md` §10): a hand-written peak list with unchecked
  coordinates and cone-shaped mountains. Never present its skyline, or which summits it says are
  visible, as real.
- `design/DESIGN.md` headings are TOC anchor targets: no em-dashes, en-dashes, slashes or colons in
  them; the metadata stanza keeps two trailing spaces on every line but the last.

## Before the first line of Monkey C

1. Follow the playbook's `new-face.md` from step 0. Face-specific answers so far:
   - Name: `garmin-panorama-time`, app `Panorama Time`, Premium `Panorama Time Premium`.
   - Display policy: AMOLED first; MIP only if depth can be shown without colour (`DESIGN.md` §6.4).
   - Still to ask: the watch the owner wears for this face (default `DEVICE`, font reference), and
     the Lite and Premium split.
2. Settle the open questions marked first or spike in `DESIGN.md` §15, above all:
   - **Spikes on a watch**: heading from a watch face, awake and in low power; the last known
     position and its age; the background service's interval and size limit (`DESIGN.md` §12).
   - **The label rule** (`DESIGN.md` §7.1, §11): the v0.1 rule names a single summit with more
     confidence than the heading allows.
   - **Terrain data** (`DESIGN.md` §13): the embedded cone model or a DEM skyline service, and the
     payload format within the background limit.
3. The peakfinder app is a separate, later project (`DESIGN.md` §11).
