using Toybox.Application;
using Toybox.Math;

import Toybox.Lang;


// The skyline all round one place: the simulator's model (design/DESIGN.md section 10.2) on the
// watch. SYNTHETIC terrain: every mountain is a cone or a dome.
//
// It takes two to three million instructions, and a watch face may run 240,000 in one call. So it is
// worked out in slices, step(), one for each update of the face, and drawn once done.
//
// It takes the highest angle in each of 720 directions half a degree apart, for each of the ten
// distance bands. The simulator looks every 0.1 degrees; to lose no summit between two directions,
// each cone's top goes into the direction nearest to it. What is left at the end is the corners of
// each band's ridge where it shows: drawing is done every second, and has the same limit.
class Skyline {

    static const COLUMNS = 720;
    static const BANDS = 10;
    // The bands' near edges, metres.
    static const EDGES = [0, 6000, 12000, 20000, 30000, 45000, 65000, 90000, 125000, 170000] as Array<Number>;
    // The plain the mountains stand on, and the height snow starts at.
    static const PLAIN = 450;
    static const SNOW = 2600;

    private enum { LOADING, PLACES, TOPS, SORTING, CONES, HIDING, CORNERS, SUMMITS, DONE }

    // The place: 1e-5 degrees, and the height given for it, or null.
    var latitude as Number;
    var longitude as Number;
    var height as Number or Null;
    // The eye's height: the one given, but never under the model's own ground there. Mountains are
    // cones, and their feet fill the valleys: from inside one its slopes would stand up like walls
    // all round. Without a height, the ground.
    var eye as Number = PLAIN;

    // The corners of each band's ridge, the nearest band first, in order of direction and round
    // again: columnOf, valueOf and isSnow read them. Between two corners the ridge is straight,
    // and between two of value 0 there is none.
    var corners as Array< Array<Number> > = [] as Array< Array<Number> >;
    private var _low as Float = 0.0f;
    private var _scale as Float = 1.0f;
    // Cones near enough to be seen.
    private var _near as Number = 0;

    // The lowest the skyline gets less 0.05 degrees, where the horizon line is drawn, and the
    // highest, with its bearing.
    var base as Float = 0.0f;
    var top as Float = 0.0f;
    var topBearing as Float = 0.0f;
    // What can be seen and named.
    var summits as Array<Summit> = [] as Array<Summit>;

    // The rest is only for while it is worked out, and let go then. The angles in bytes, 720 for
    // each band; 0 for none, or for hidden behind nearer terrain. Two bytes a direction, a bit a
    // band: whether the terrain is above SNOW.
    private var _angles as ByteArray = new [BANDS * COLUMNS]b;
    private var _snow as ByteArray = new [2 * COLUMNS]b;
    // The cones, their distances and bearings, the named summits in order of bearing with the
    // skyline's angle at each, and where the work stands.
    private var _cones as Array<Number> = [] as Array<Number>;
    private var _tiers as Array<Number> = [] as Array<Number>;
    private var _distance as Array<Float> = [] as Array<Float>;
    private var _bearing as Array<Float> = [] as Array<Float>;
    private var _order as Array<Number> = [] as Array<Number>;
    private var _over as Array<Float> = [] as Array<Float>;
    private var _stage as Number = LOADING;
    private var _next as Number = 0;
    private var _sinLat as Float = 0.0f;
    private var _cosLat as Float = 0.0f;
    // The bands hidden in the direction before the next one, and in it.
    private var _before as Number = 0;
    private var _here as Number = 0;
    private var _lowest as Number = 255;

    function initialize(latitude as Number, longitude as Number, height as Number or Null) {
        self.latitude = latitude;
        self.longitude = longitude;
        self.height = height;
        if (height != null) {
            eye = height;
        }
    }

    function isDone() as Boolean {
        return _stage == DONE;
    }

    // No known mountain near enough to be seen: nothing but a plain.
    function isEmpty() as Boolean {
        return _near == 0;
    }

    // One slice of the work, of about so many instructions. True once it is all done.
    function step(budget as Number) as Boolean {
        for (var spent = 0; spent < budget && _stage != DONE; ) {
            spent += work();
        }
        return _stage == DONE;
    }

    // The next piece of work. Returns about how many instructions it took: measured in the
    // simulator, by how many pieces of each kind fit in one call before the watchdog ends it.
    private function work() as Number {
        var i = _next;
        _next += 1;
        switch (_stage) {
            case LOADING:
                load();
                next(PLACES);
                return 12000;
            case PLACES:
                placeCone(i);
                if (_next == _distance.size()) {
                    level();
                    next(TOPS);
                }
                return 650;
            case TOPS:
                findTop(i);
                if (_next == _distance.size()) {
                    // At least a degree from the lowest to the highest, or the stretch to fill the
                    // panorama would make a ridge of nothing.
                    top = top < _low + 0.95f ? _low + 0.95f : top;
                    _scale = 254 / (top - _low);
                    next(SORTING);
                }
                return 250;
            case SORTING:
                var moved = sortSummit(i);
                if (_next == _tiers.size()) {
                    next(CONES);
                }
                return 100 + 45 * moved;
            case CONES:
                var spent = addCone(i);
                if (_next == _distance.size()) {
                    next(HIDING);
                    _before = hiddenAt(COLUMNS - 1);
                    _here = hiddenAt(0);
                }
                return spent;
            case HIDING:
                clearHidden(i);
                if (_next == COLUMNS) {
                    base = angleOf(_lowest) - 0.05f;
                    next(CORNERS);
                }
                return 660;
            case CORNERS:
                corners.add(cornersOf(i));
                if (_next == BANDS) {
                    _angles = []b;
                    _snow = []b;
                    next(SUMMITS);
                }
                return 30000;
            default:
                nameSummit(i);
                if (_next == _tiers.size()) {
                    finish();
                }
                return 300;
        }
    }

    private function next(stage as Number) as Void {
        _stage = stage;
        _next = 0;
    }

    function angleOf(value as Number) as Float {
        return _low + (value - 1) / _scale;
    }

    // A corner is column * 512 + 256 if it is snow + value.
    static function columnOf(corner as Number) as Number {
        return corner >> 9;
    }

    static function valueOf(corner as Number) as Number {
        return corner & 0xFF;
    }

    static function isSnow(corner as Number) as Boolean {
        return (corner & 0x100) != 0;
    }

    // ---- the work ---------------------------------------------------------------------------

    private function load() as Void {
        _cones = Application.loadResource(Rez.JsonData.Elements) as Array<Number>;
        _tiers = Application.loadResource(Rez.JsonData.Tiers) as Array<Number>;
        _distance = new [_cones.size() / 4] as Array<Float>;
        _bearing = new [_cones.size() / 4] as Array<Float>;
        _order = new [_tiers.size()] as Array<Number>;
        _over = new [_tiers.size()] as Array<Float>;
        _sinLat = Math.sin(latitude * 1e-5f * Geo.RADIANS).toFloat();
        _cosLat = Math.cos(latitude * 1e-5f * Geo.RADIANS).toFloat();
        // The plain fills the nearest band all round.
        for (var c = 0; c < COLUMNS; c++) {
            _angles[c] = 1;
        }
    }

    // Where a cone is from here, and whether the place is on it, higher than on those before.
    private function placeCone(i as Number) as Void {
        var north = (_cones[4 * i] - latitude) * 1e-5f * Geo.RADIANS;
        var east = (_cones[4 * i + 1] - longitude) * 1e-5f * Geo.RADIANS;
        var cosThere = Math.cos(_cones[4 * i] * 1e-5f * Geo.RADIANS);
        var halfNorth = Math.sin(north / 2);
        var halfEast = Math.sin(east / 2);
        var d = 2 * Geo.EARTH * Math.asin(Math.sqrt(halfNorth * halfNorth + _cosLat * cosThere * halfEast * halfEast));
        // The usual formula's difference of two products, written so that 32 bits are enough.
        var b = Math.atan2(Math.sin(east) * cosThere, Math.sin(north) + 2 * _sinLat * cosThere * halfEast * halfEast);
        _distance[i] = d.toFloat();
        _bearing[i] = Geo.norm((b * Geo.DEGREES).toFloat());
        var height = _cones[4 * i + 2];
        var slope = _cones[4 * i + 3] * 1e-4f;
        if (d * slope < height - PLAIN) {
            var ground = Math.ceil(isDome(i) ? domeAt(height, d * slope / (height - PLAIN)) : height - d * slope).toNumber();
            eye = ground > eye ? ground : eye;
        }
    }

    // The lowest the skyline can get: a plain's own horizon, below the eye's level the higher the
    // eye is.
    private function level() as Void {
        _low = eye > PLAIN + 1 ? -(Math.sqrt(4 * (eye - PLAIN) * Geo.DROP) * Geo.DEGREES).toFloat() : 0.0f;
        top = _low;
    }

    // The highest it gets, and so the range of angles the bytes have to hold.
    private function findTop(i as Number) as Void {
        if (inRange(i)) {
            _near += 1;
            var angle = topAngle(i);
            if (angle > top) {
                top = angle;
                topBearing = _bearing[i];
            }
        }
    }

    // Hills are domes, where the mountains and what stands beside them are cones.
    private function isDome(cone as Number) as Boolean {
        return cone < _tiers.size() && _cones[4 * cone + 2] < 1500;
    }

    // Too near to be a view, or too far to be seen.
    private function inRange(cone as Number) as Boolean {
        return _distance[cone] >= 300 && _distance[cone] <= 260000;
    }

    // The angle of a cone's top above the eye's level.
    private function topAngle(cone as Number) as Float {
        var d = _distance[cone];
        return (Math.atan2(_cones[4 * cone + 2] - d * d * Geo.DROP - eye, d) * Geo.DEGREES).toFloat();
    }

    // Puts a named summit in its place by bearing, among those before it. Returns how many moved.
    private function sortSummit(i as Number) as Number {
        var j = i - 1;
        while (j >= 0 && _bearing[_order[j]] > _bearing[i]) {
            _order[j + 1] = _order[j];
            j -= 1;
        }
        _order[j + 1] = i;
        _over[i] = _low;
        return i - 1 - j;
    }

    // Draws a cone into its band, and raises the skyline at every named summit it stands before
    // or behind. Returns about how many instructions that took.
    private function addCone(cone as Number) as Number {
        var d = _distance[cone];
        var height = _cones[4 * cone + 2];
        if (!inRange(cone) || height <= PLAIN) {
            return 100;
        }
        var b = _bearing[cone];
        var slope = _cones[4 * cone + 3] * 1e-4f;
        var radius = (height - PLAIN) / slope;
        // How far to each side of its top it reaches, seen from here; all round, nearly, from
        // a place that stands on it.
        var half = radius >= d ? 89.0f : (Math.asin(radius / d) * Geo.DEGREES).toFloat();
        var dome = isDome(cone);
        var band = BANDS - 1;
        while (d < EDGES[band]) {
            band -= 1;
        }

        var first = Math.ceil((b - half) * 2).toNumber();
        var last = Math.floor((b + half) * 2).toNumber();
        var row = band * COLUMNS;
        var byte = band >> 3;
        var bit = 1 << (band & 7);
        for (var i = first; i <= last; i++) {
            var away = (i * 0.5f - b) * Geo.RADIANS;
            var along = d * Math.cos(away);
            if (along < 100) {
                continue;
            }
            var across = d * Math.sin(away);
            if (across < 0) {
                across = -across;
            }
            var h = dome ? domeAt(height, across / radius) : height - slope * across;
            if (h <= PLAIN) {
                continue;
            }
            var angle = Math.atan2(h - along * along * Geo.DROP - eye, along) * Geo.DEGREES;
            if (angle > _low) {
                put(row, byte, bit, (i + COLUMNS) % COLUMNS, angle.toFloat(), h > SNOW);
            }
        }
        var tip = topAngle(cone);
        if (tip > _low) {
            put(row, byte, bit, Math.round(b * 2).toNumber() % COLUMNS, tip, height > SNOW);
        }
        return 350 + (last - first + 1) * 120 + raiseSummits(cone, b, half, d, height, slope, radius, dome);
    }

    // A dome's height a share of its radius away from its middle.
    private function domeAt(height as Number, share as Decimal) as Numeric {
        var under = 1 - share * share;
        return under <= 0 ? PLAIN : PLAIN + (height - PLAIN) * under * Math.sqrt(under);
    }

    private function put(row as Number, byte as Number, bit as Number, column as Number, angle as Float, snow as Boolean) as Void {
        var value = 1 + ((angle - _low) * _scale + 0.5f).toNumber();
        if (value > 255) {
            value = 255;
        }
        if (value > _angles[row + column]) {
            _angles[row + column] = value;
            var at = 2 * column + byte;
            _snow[at] = snow ? (_snow[at] | bit) : (_snow[at] & ~bit & 0xFF);
        }
    }

    // The skyline at the named summits' own bearings, which the half-degree directions are too
    // coarse for: whether a summit shows can hang on a few hundredths of a degree.
    private function raiseSummits(cone as Number, b as Float, half as Float, d as Float, height as Number, slope as Float,
            radius as Float, dome as Boolean) as Number {
        var count = _order.size();
        var from = Geo.norm(b - half);
        // The first summit at or past from, by halving.
        var low = 0;
        var high = count;
        while (low < high) {
            var middle = (low + high) / 2;
            if (_bearing[_order[middle]] < from) {
                low = middle + 1;
            } else {
                high = middle;
            }
        }
        var n = 0;
        while (n < count) {
            var summit = _order[(low + n) % count];
            var past = Geo.norm(_bearing[summit] - from);
            if (past > 2 * half) {
                break;
            }
            n += 1;
            var away = (past - half) * Geo.RADIANS;
            var along = d * Math.cos(away);
            if (along < 100) {
                continue;
            }
            var across = d * Math.sin(away);
            if (across < 0) {
                across = -across;
            }
            var h = dome ? domeAt(height, across / radius) : height - slope * across;
            if (h > PLAIN) {
                var angle = (Math.atan2(h - along * along * Geo.DROP - eye, along) * Geo.DEGREES).toFloat();
                if (angle > _over[summit]) {
                    _over[summit] = angle;
                }
            }
        }
        return 200 + n * 150;
    }

    // The bands hidden behind nearer ones in a direction, a bit each.
    private function hiddenAt(column as Number) as Number {
        var front = 0;
        var behind = 0;
        for (var k = 0, at = column; k < BANDS; k++, at += COLUMNS) {
            var value = _angles[at];
            if (value <= front) {
                behind |= 1 << k;
            } else {
                front = value;
            }
        }
        if (front < _lowest) {
            _lowest = front;
        }
        return behind;
    }

    // Takes out what is hidden in a direction and in both beside it, so that it is not drawn only
    // to be drawn over. Beside a direction where it shows it stays: the ridge leads there. Taking
    // a hidden value out leaves it hidden, so the order does not matter.
    private function clearHidden(column as Number) as Void {
        var after = hiddenAt((column + 1) % COLUMNS);
        var gone = _before & _here & after;
        for (var k = 1, at = column + COLUMNS; k < BANDS; k++, at += COLUMNS) {
            if ((gone & (1 << k)) != 0) {
                _angles[at] = 0;
            }
        }
        _before = _here;
        _here = after;
    }

    // Where a band's ridge turns: nothing where it runs level, or where there is none. A level
    // ridge still has a corner every quarter turn, so that no stretch is longer.
    private function cornersOf(band as Number) as Array<Number> {
        var found = [] as Array<Number>;
        var row = band * COLUMNS;
        var byte = band >> 3;
        var bit = 1 << (band & 7);
        var before = _angles[row + COLUMNS - 1];
        var here = _angles[row];
        for (var c = 0; c < COLUMNS; c++) {
            var after = _angles[row + (c + 1 < COLUMNS ? c + 1 : 0)];
            if (here != before || here != after || (here != 0 && c % 180 == 0)) {
                found.add((c << 9) + (here != 0 && (_snow[2 * c + byte] & bit) != 0 ? 0x100 : 0) + here);
            }
            before = here;
            here = after;
        }
        return found;
    }

    // A named summit can be seen if nothing nearer hides it, by 0.03 degrees.
    private function nameSummit(s as Number) as Void {
        if (inRange(s)) {
            var angle = topAngle(s);
            if (angle >= _over[s] - 0.03f) {
                summits.add(new Summit(s, _tiers[s], _bearing[s], angle, _distance[s], _cones[4 * s + 2]));
            }
        }
    }

    private function finish() as Void {
        _cones = [] as Array<Number>;
        _tiers = [] as Array<Number>;
        _distance = [] as Array<Float>;
        _bearing = [] as Array<Float>;
        _order = [] as Array<Number>;
        _over = [] as Array<Float>;
        next(DONE);
    }

}
