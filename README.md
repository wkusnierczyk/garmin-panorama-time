# Panorama Time

A Garmin Connect IQ watch face that draws the mountain skyline you would see from where you stand,
facing where the watch's 12 o'clock points. The summit ahead is named, with its height and distance;
the time sits above the panorama and a compass ribbon below it.

Status: in development; not in the Connect IQ store yet.

**The skyline is synthetic.** It comes from a hand-written list of about 80 summits around Zürich and
the Alps, each modelled as a cone, with made-up ridges between them. It is good enough to judge the
design, not to tell what can be seen from a place. Real terrain comes before any release.

## Build

```sh
make build      # PanoramaTimeDev.prg, the development build, for the epix Pro (Gen 2) 47 mm
make sideload   # build for the watch connected by USB and copy it over
make help       # every target and variable
```

What these need is in [Development](docs/development.md).

## More

- [Devices](docs/devices.md): every supported watch, by screen, and why the others are left out.
- [Fonts](docs/fonts.md): the typefaces, their licence and their size on every screen.
- [Graphics](docs/graphics.md): the launcher icon and the store's images.
- [Development](docs/development.md): build, sideload, test, the two editions and the layout.
- [Design](design/DESIGN.md), the design record, and the [simulator](design/demo/panorama.html), its
  behavioural reference: open it in a browser, drag the face to turn, pick a location.
- [Changelog](CHANGELOG.md).
