# Development

macOS and Linux. The Connect IQ SDK comes from Garmin's SDK manager; the `Makefile` reads the one
selected there, or takes `SDK_BIN=/path/to/sdk/bin`. Clone with [Git LFS](https://git-lfs.com)
installed: the images and the typefaces are LFS objects, and a clone without it builds a face with a
broken icon.

```sh
make help                        # every target and variable
make build                       # PanoramaTimeDev.prg, for the epix Pro (Gen 2) 47 mm
make build EDITION=lite          # PanoramaTime.prg
make build EDITION=premium DEVICE=fr965
make run                         # build and load into the simulator
make test                        # the unit tests, in the simulator; one EDITION at a time
make sideload                    # build for the watch connected by USB and copy it over
make export EDITION=premium      # the store bundle, export/PanoramaTimePremium-<version>.iq
make check                       # every consistency check that needs no SDK
```

Every build is signed. `DEV_KEY` defaults to `../garmin-keys/developer_key`, beside the checkout; the
SDK's documentation says how to make one. The key never enters the repository.

## Editions

One source tree builds three apps, each with its own manifest, application id and name: the two store
editions, and the development build, which is what `make build` makes.

| | Lite | Premium | Development |
|:--|:--|:--|:--|
| Jungles | `monkey.jungle;lite.jungle` | `monkey.jungle;premium.jungle` | `monkey.jungle;dev.jungle` |
| Manifest | `manifest.xml` | `manifest-premium.xml` | `manifest-dev.xml` |
| Adds | | `premium/source`, `premium/resources-base` | Premium's, `dev/source`, `dev/resources-base` |

`monkey.jungle` holds what they share and names no manifest, so it does not build alone. Code asks
`Edition.isPremium()`. The settings are Premium's, listed in `source/utils/Options.mc`; `make
check-settings` holds the design, the watch's menu, the phone's screen and the properties to that list.
`make check-manifests` holds the manifests to their pinned ids, to each other
and to the one permission the face asks for (`Positioning`), and `make check-lite` proves that Lite's
release build does not depend on any Premium-only file.

## The development build

It draws the same face, and has two more rows in its menu on the watch (the face's *Customize*): an
*Edition* switch, and *Figures*, on at first, which draws a page of measurements in the face's place while
the watch is awake. They answer what only a watch can
(wkusnierczyk/garmin-panorama-time#8):

| Line | What it says |
|:--|:--|
| `awake`, `always-on` | updates / those without a heading / those where it had turned by a degree |
| `woke`, `moved` | the heading when the wrist came up, and how long until it changed |
| `fix`, `age` | the last known position, its quality (1 is *last known*) and its age |
| `height` | the fix's, and the barometer's now |
| `update` | milliseconds for the last update, and the longest |
| `apart`, `sky` | the shortest time between two updates; updates and milliseconds awake for the last skyline |
| `memory` | used, and all |

They are kept while the same build is installed. The build also logs waking, sleeping with the counts so
far, the heading's first move and each skyline to `GARMIN/Apps/LOGS/PanoramaTimeDev.TXT`,
which `make sideload` creates, as the watch writes no log without it.

## CI

`.github/workflows/build.yml` runs on every push to `main` and `dev-*` and on every pull request: the
checks, the two editions and the development build for every screen size, both store bundles, and the
three builds' tests on three watches. It runs in `ghcr.io/wkusnierczyk/connectiq-tester`, a private image with the SDK and the device
definitions, which has to grant this repository read access.

## Releases

**None before the terrain is real**: the store texts and the pictures wait for it too.

A `v*` tag on `main` makes a draft GitHub release with both editions' signed bundles
(`.github/workflows/release.yml`). Before tagging:

1. Give each edition that changed its new version in its manifest, and write
   `store/<edition>/whats-new-<version>.txt` for it.
2. Give `CHANGELOG.md` a `## X.Y.Z -- YYYY-MM-DD` section.
3. `make check-release VERSION=X.Y.Z` says what is still missing.

The signing key is to be the `DEVELOPER_KEY` secret of a `release` environment whose only deployment
rule admits `v*` tags; set both up before the first tag. The secret is base64 of the DER key:
`base64 < developer_key | gh secret set DEVELOPER_KEY --env release`.

Uploading a bundle to the Connect IQ store is done by hand, and publishes at once.

## Layout

| Path | What it is |
|:--|:--|
| `design/` | the design record and the browser simulator |
| `source/` | the face; the arithmetic in `source/utils/`, its tests in `source/tests/` |
| `premium/` | what only Premium has |
| `dev/` | what only the development build has |
| `resources/`, `resources-round-*/` | strings, properties, drawables, the terrain, and the fonts for each screen |
| `capture/`, `graphics.jungle` | the build that takes pictures: a fixed time, place and heading |
| `tools/` | the checks and generators `make` runs |

## The design and the simulator

A change to the design changes [`design/DESIGN.md`](../design/DESIGN.md) and
[`design/demo/panorama.html`](../design/demo/panorama.html) in the same commit, with the version in
both. The document's values win; where it is silent, the simulator does.

The simulator also holds the one list of summits. `make terrain` runs its script in Node and writes
what the watch needs, `resources/terrain/`, and what the unit tests compare the watch with,
`source/tests/Golden.mc`; `make check-terrain` fails when either is out of date.

## The watchdog

A watch face may run 240,000 instructions in one call, and is ended when it runs more. Unit tests have
no such limit, so they do not show it. Drawing takes up to 120,000, at the widest field of view; the
work on a new skyline is cut into slices by the estimates in `source/utils/Skyline.mc`
([`design/DESIGN.md`](../design/DESIGN.md), section 12.4). A change to either is to be measured: run
the work in a loop in one update, print each turn, and see how many fit before the watchdog.
