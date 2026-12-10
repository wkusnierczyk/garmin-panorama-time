using Toybox.Application;
using Toybox.Application.Storage;
using Toybox.Graphics;
using Toybox.Math;
using Toybox.WatchUi;

import Toybox.Lang;


// The watch face (design/DESIGN.md): the time and the date, the skyline ahead with a summit named,
// and the compass. What to draw and where is worked out in source/utils; this draws it.
//
// Named after its role rather than View: a class that extended an app's own View overflows the
// stack in its initialiser (wkusnierczyk/garmin-heartrate-time#33).
class Face extends WatchUi.WatchFace {

    // Where the last known place is kept: the watch can forget it, across a restart for one.
    private const STORED = "place";

    private var _asleep as Boolean = false;
    private var _settings as Settings;
    private var _haze as Haze;
    private var _fonts as Fonts or Null = null;
    private var _ridges as Ridges or Null = null;
    private var _checker as Graphics.BitmapType or Null = null;

    private var _place as Place or Null = null;
    // The skyline drawn, and the one being worked out for a new place.
    private var _skyline as Skyline or Null = null;
    private var _coming as Skyline or Null = null;
    private var _names as Array<String> = [] as Array<String>;
    // Which way the face looks, and whether the compass says so: without one it looks at the
    // highest of the skyline. Always-on keeps the last of them.
    private var _heading as Float = 0.0f;
    private var _live as Boolean = false;

    function initialize(settings as Settings) {
        WatchFace.initialize();
        _settings = settings;
        _haze = new Haze(settings.shade, settings.haze);
        var stored = Storage.getValue(STORED);
        if (stored instanceof Lang.Array && stored.size() == 4) {
            _place = new Place(stored[0] as Number, stored[1] as Number, stored[2] as Number or Null, stored[3] as Number or Null);
        }
    }

    function use(settings as Settings) as Void {
        _settings = settings;
        _haze = new Haze(settings.shade, settings.haze);
    }

    // A change of power is a change of scene: drawn at once, rather than at the next minute.
    function onEnterSleep() as Void {
        _asleep = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _asleep = false;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var scene = Now.scene(_asleep);
        if (scene == Scene.HIGH_POWER) {
            locate();
            look();
        }
        draw(dc, scene);
        if (scene == Scene.HIGH_POWER) {
            work();
        }
    }

    // ---- what there is to see ---------------------------------------------------------------

    private function locate() as Void {
        var place = Now.place();
        var known = _place;
        if (place != null) {
            if (place.height == null && known != null) {
                place.height = known.height;
            }
            if (known == null || known.isOlderThan(place)) {
                Storage.setValue(STORED, [place.latitude, place.longitude, place.height, place.when] as Array<Storage.ValueType>);
                _place = place;
            }
            known = place;
        }
        if (known == null) {
            return;
        }
        var last = _coming != null ? _coming : _skyline;
        if (last == null || known.isAwayFrom(last.latitude, last.longitude, last.eye)) {
            var height = known.height;
            _coming = new Skyline(known.latitude, known.longitude, height != null ? height : Skyline.PLAIN);
        }
    }

    private function look() as Void {
        var heading = Now.heading();
        _live = heading != null;
        if (heading != null) {
            _heading = heading;
        } else if (_skyline != null) {
            _heading = (_skyline as Skyline).topBearing;
        }
    }

    // A slice of the skyline being worked out, and another update soon for the next. Not a timer:
    // starting one in low power ends a watch face.
    private function work() as Void {
        var coming = _coming;
        if (coming == null) {
            return;
        }
        // One update may run 240,000 instructions, and drawing a skyline takes up to 120,000 of
        // them; a single piece of the work takes up to 45,000. Until there is a skyline to draw,
        // the work can have more.
        if (coming.step(_skyline != null ? 40000 : 130000)) {
            _skyline = coming;
            _coming = null;
            if (_names.size() == 0) {
                _names = Application.loadResource(Rez.JsonData.SummitNames) as Array<String>;
            }
        }
        WatchUi.requestUpdate();
    }

    // ---- drawing ----------------------------------------------------------------------------

    private function draw(dc as Graphics.Dc, scene as Number) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        if (scene == Scene.OFF) {
            return;
        }
        dc.setAntiAlias(true);
        var size = dc.getWidth();
        if (_ridges == null) {
            _ridges = new Ridges(size);
        }
        var ridges = _ridges as Ridges;
        var skyline = _skyline;
        var awake = scene == Scene.HIGH_POWER;
        if (skyline != null && !skyline.isFlat()) {
            // Always-on draws the ridges alone, two pixels thick: the mask takes half of them.
            ridges.draw(dc, skyline, _haze, _heading, _settings.view, awake && _settings.filled,
                !awake ? 2.0f / size : _settings.filled ? 0.0026f : 0.0034f);
        }
        drawTime(dc, size);
        drawDate(dc, size);
        if (!awake) {
            drawMask(dc, size);
            return;
        }
        dc.setColor(0x2A3038, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(0, Layout.horizon(size), size, Layout.horizon(size));
        if (_live || skyline != null) {
            drawCompass(dc, size);
        }
        drawSummits(dc, size, ridges);
        var place = _place;
        var age = place != null ? place.age(Now.seconds()) : null;
        if (age != null) {
            drawText(dc, size / 2, 0.925f, fonts().data, 0x7C8792, age);
        }
    }

    // Hours and minutes in cells of one width, whatever the digits.
    private function drawTime(dc as Graphics.Dc, size as Number) as Void {
        var clock = Now.clockTime();
        var hours = fonts().hours;
        var minutes = fonts().minutes;
        var hourWidth = dc.getTextWidthInPixels("00", hours);
        var minuteWidth = dc.getTextWidthInPixels("00", minutes);
        var colonWidth = dc.getTextWidthInPixels(":", minutes) * 1.15f;
        var left = size / 2.0f - (hourWidth + colonWidth + minuteWidth) / 2;
        var middle = left + hourWidth + colonWidth / 2;
        var right = left + hourWidth + colonWidth;
        drawText(dc, Math.round(left + hourWidth / 2.0f).toNumber(), 0.27f, fonts().hours, 0xFFFFFF, Clock.hour(clock.hour, Now.is24Hour()));
        // Raised by a twentieth of the digits' size, to stand between them.
        drawText(dc, Math.round(middle).toNumber(), 0.27f - 0.05f * 0.175f, fonts().minutes, 0x58626D, ":");
        drawText(dc, Math.round(right + minuteWidth / 2.0f).toNumber(), 0.27f, fonts().minutes, 0xA3B9CF, clock.min.format("%02d"));
    }

    // The date, letter by letter, 0.004 of the screen apart.
    private function drawDate(dc as Graphics.Dc, size as Number) as Void {
        var date = Now.date();
        var letters = Clock.date(date.day_of_week as Number, date.day, date.month as Number).toCharArray();
        var small = fonts().small;
        var space = 0.004f * size;
        var width = 0.0f;
        for (var i = 0; i < letters.size(); i++) {
            width += dc.getTextWidthInPixels(letters[i].toString(), small) + space;
        }
        var x = size / 2.0f - width / 2;
        dc.setColor(0x7C8792, Graphics.COLOR_TRANSPARENT);
        var top = Layout.px(0.335f, size) - Graphics.getFontAscent(small);
        for (var i = 0; i < letters.size(); i++) {
            dc.drawText(Math.round(x).toNumber(), top, small, letters[i].toString(), Graphics.TEXT_JUSTIFY_LEFT);
            x += dc.getTextWidthInPixels(letters[i].toString(), small) + space;
        }
    }

    private function drawCompass(dc as Graphics.Dc, size as Number) as Void {
        var horizon = Layout.horizon(size);
        var half = _settings.view / 2.0f;
        var top = horizon + Layout.px(0.012f, size);
        dc.setPenWidth(Layout.atLeast(1, 0.0033f, size));
        for (var d = Math.ceil((_heading - half) / 5).toNumber() * 5; d <= _heading + half; d += 5) {
            var x = xOf(d.toFloat(), size);
            var degrees = (d + 360) % 360;
            var major = degrees % 45 == 0;
            dc.setColor(major ? 0x8A939C : 0x4A5058, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(x, top, x, top + Layout.px(major ? 0.03f : degrees % 10 == 0 ? 0.02f : 0.011f, size));
            if (major) {
                drawText(dc, x, 0.808f, fonts().small, degrees == 0 ? 0xFF5A4E : 0x8A939C, Compass.letters(degrees));
            }
        }
        dc.setPenWidth(1);
        if (_live) {
            // The caret: where 12 o'clock points.
            var tip = horizon + Layout.px(0.006f, size);
            var foot = horizon + Layout.px(0.034f, size);
            var side = Layout.px(0.016f, size);
            var edge = Layout.atLeast(1, 0.004f, size);
            var x = size / 2;
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[x, tip - edge], [x - side - edge, foot + edge], [x + side + edge, foot + edge]]);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[x, tip], [x - side, foot], [x + side, foot]]);
        }
        drawText(dc, size / 2, 0.878f, fonts().heading, _live ? 0xC9D3DC : 0x7C8792, Compass.readout(_heading));
    }

    // The summit ahead with its name, its height and its distance, and the others as dots; or what
    // the face cannot show, and why.
    private function drawSummits(dc as Graphics.Dc, size as Number, ridges as Ridges) as Void {
        var skyline = _skyline;
        if (_place == null) {
            drawText(dc, size / 2, 0.432f, fonts().name, 0xFFFFFF, Application.loadResource(Rez.Strings.NoPlace) as String);
            drawText(dc, size / 2, 0.48f, fonts().data, 0xFFB020, Application.loadResource(Rez.Strings.NoPlaceHint) as String);
            return;
        }
        if (skyline == null) {
            return;
        }
        if (skyline.isFlat()) {
            drawText(dc, size / 2, 0.432f, fonts().name, 0xFFFFFF, Application.loadResource(Rez.Strings.NoSummits) as String);
            drawText(dc, size / 2, 0.48f, fonts().data, 0xFFB020, Application.loadResource(Rez.Strings.NoSummitsHint) as String);
            return;
        }
        var named = Label.pick(skyline.summits, _heading, _settings.view);
        if (_settings.dots) {
            dc.setColor(0x7C8792, Graphics.COLOR_TRANSPARENT);
            for (var i = 0; i < skyline.summits.size(); i++) {
                var summit = skyline.summits[i];
                var off = Geo.turn(summit.bearing, _heading);
                if (summit != named && summit.tier <= 2 && off.abs() <= _settings.view / 2.0f) {
                    dc.fillCircle(xOf(_heading + off, size), ridges.yOf(skyline, summit.angle) - Layout.px(0.016f, size),
                        Layout.radius(1, 0.0045f, size));
                }
            }
        }
        if (named != null) {
            drawLabel(dc, size, named, xOf(_heading + Geo.turn(named.bearing, _heading), size), ridges.yOf(skyline, named.angle));
        }
    }

    private function drawLabel(dc as Graphics.Dc, size as Number, summit as Summit, x as Number, y as Number) as Void {
        var name = _names[summit.index];
        var data = Label.data(summit);
        var nameWidth = dc.getTextWidthInPixels(name, fonts().name);
        var dataWidth = dc.getTextWidthInPixels(data, fonts().data);
        var centre = Layout.labelCentre(x, nameWidth > dataWidth ? nameWidth : dataWidth, size);
        drawLeader(dc, size, centre, Layout.px(0.5f, size), x, y - Layout.px(0.022f, size));
        drawText(dc, centre, 0.432f, fonts().name, 0xFFFFFF, name);
        drawText(dc, centre, 0.48f, fonts().data, 0xFFB020, data);
        var radius = Layout.radius(2, 0.0095f, size);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, radius + Layout.atLeast(1, 0.00175f, size));
        dc.setColor(0xFFB020, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, radius);
    }

    // A dashed line from the label down to the summit, if there is room for one.
    private function drawLeader(dc as Graphics.Dc, size as Number, x1 as Number, y1 as Number, x2 as Number, y2 as Number) as Void {
        if (y2 <= y1) {
            return;
        }
        var dash = Layout.atLeast(1, 0.005f, size);
        var gap = Layout.atLeast(2, 0.008f, size);
        var length = Math.sqrt((x2 - x1) * (x2 - x1) + (y2 - y1) * (y2 - y1));
        var east = (x2 - x1) / length;
        var south = (y2 - y1) / length;
        dc.setColor(0x6E7882, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(Layout.atLeast(1, 0.003f, size));
        for (var at = 0.0f; at < length; at += dash + gap) {
            var end = at + dash < length ? at + dash : length;
            dc.drawLine(x1 + east * at, y1 + south * at, x1 + east * end, y1 + south * end);
        }
        dc.setPenWidth(1);
    }

    // Blacks out every other pixel of the screen, the other half the next minute: so no pixel
    // stays lit for two minutes running, and only half of what is drawn is lit.
    private function drawMask(dc as Graphics.Dc, size as Number) as Void {
        if (_checker == null) {
            _checker = WatchUi.loadResource(Rez.Drawables.Checker) as Graphics.BitmapType;
        }
        var checker = _checker as Graphics.BitmapType;
        for (var y = 0; y < size; y += Scene.CHECKER) {
            for (var x = Scene.checkerLeft(0, y, Now.seconds() / 60); x < size; x += Scene.CHECKER) {
                dc.drawBitmap(x, y, checker);
            }
        }
    }

    // Where a bearing is on the screen.
    private function xOf(bearing as Float, size as Number) as Number {
        return Math.round(size / 2.0f + (bearing - _heading) * size / _settings.view).toNumber();
    }

    // A text centred at x, with its baseline a share of the screen down.
    private function drawText(dc as Graphics.Dc, x as Number, baseline as Float, font as Graphics.FontType, colour as Number, text as String) as Void {
        dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, Layout.px(baseline, dc.getHeight()) - Graphics.getFontAscent(font), font, text, Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function fonts() as Fonts {
        var fonts = _fonts;
        if (fonts == null) {
            fonts = new Fonts();
            _fonts = fonts;
        }
        return fonts;
    }

}
