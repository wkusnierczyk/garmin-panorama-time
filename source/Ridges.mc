using Toybox.Graphics;
using Toybox.Math;

import Toybox.Lang;


// Draws the skyline's bands, the farthest first, each from its ridge down to the horizon line and
// then its ridge (design/DESIGN.md sections 5 and 6).
class Ridges {

    // fillPolygon takes 64 points, two of them on the horizon line.
    private const CORNERS = 60;

    private var _size as Number;
    private var _horizon as Number;
    private var _peak as Float;
    // The stretch of ridge being drawn: its corners, and whether the terrain there is snow.
    private var _x as Array<Number> = [] as Array<Number>;
    private var _y as Array<Number> = [] as Array<Number>;
    private var _snow as Array<Boolean> = [] as Array<Boolean>;

    function initialize(size as Number) {
        _size = size;
        _horizon = Layout.horizon(size);
        _peak = size * 0.505f;
    }

    // Pixels for a degree of height: the highest of the whole skyline reaches the panorama's top.
    private function stretch(skyline as Skyline) as Float {
        return (_horizon - _peak) / (skyline.top - skyline.base);
    }

    function yOf(skyline as Skyline, angle as Float) as Number {
        return Math.round(_horizon - (angle - skyline.base) * stretch(skyline)).toNumber();
    }

    // filled draws the bands in their colours; without it they are black, and only hide what is
    // behind them. width is the ridge lines' share of the screen.
    function draw(dc as Graphics.Dc, skyline as Skyline, haze as Haze, heading as Float, view as Number, filled as Boolean,
            width as Float) as Void {
        // A direction is half a degree.
        var each = _size * 0.5f / view;
        var first = (heading - view / 2.0f) * 2;
        var last = first + 2 * view;
        // The lowest value's height, 1's, and a step's.
        var bottom = _horizon - (skyline.angleOf(1) - skyline.base) * stretch(skyline);
        var step = (skyline.angleOf(2) - skyline.angleOf(1)) * stretch(skyline);

        for (var band = Skyline.BANDS - 1; band >= 0; band--) {
            var corners = skyline.corners[band];
            var count = corners.size();
            if (count == 0) {
                continue;
            }
            var pen = Math.round(width * _size * haze.weight[band]).toNumber();
            dc.setPenWidth(pen < 1 ? 1 : pen);
            var fill = filled ? haze.fill[band] : Graphics.COLOR_BLACK;
            // From the last corner left of the screen to the first right of it, round the circle
            // as often as it takes: lap is added to a corner's column.
            var lap = first < 0 ? -Skyline.COLUMNS : 0;
            var i = lastBefore(corners, first - lap);
            if (i < 0) {
                i = count - 1;
                lap -= Skyline.COLUMNS;
            }
            var x = 0;
            var before = 0;
            var column = 0;
            while (column <= last) {
                var corner = corners[i];
                column = (corner >> 9) + lap;
                var value = corner & 0xFF;
                if (value == 0 && before == 0) {
                    // Between two ridges: this corner starts the next.
                    _x = [] as Array<Number>;
                    _y = [] as Array<Number>;
                    _snow = [] as Array<Boolean>;
                }
                x = Math.round((column - first) * each).toNumber();
                _x.add(x);
                _y.add(value == 0 ? _horizon : Math.round(bottom - (value - 1) * step).toNumber());
                _snow.add((corner & 0x100) != 0);
                if (value == 0 && _x.size() > 1) {
                    drawStretch(dc, fill, haze.line[band], haze.snow[band]);
                    _x = [x] as Array<Number>;
                    _y = [_horizon] as Array<Number>;
                    _snow = [false] as Array<Boolean>;
                }
                before = value;
                i += 1;
                if (i == count) {
                    i = 0;
                    lap += Skyline.COLUMNS;
                }
            }
            if (_x.size() > 1) {
                drawStretch(dc, fill, haze.line[band], haze.snow[band]);
            }
            _x = [] as Array<Number>;
            _y = [] as Array<Number>;
            _snow = [] as Array<Boolean>;
        }
        dc.setPenWidth(1);
    }

    // The last corner at or before a direction, or -1.
    private function lastBefore(corners as Array<Number>, column as Float) as Number {
        var low = 0;
        var high = corners.size();
        while (low < high) {
            var middle = (low + high) / 2;
            if ((corners[middle] >> 9) <= column) {
                low = middle + 1;
            } else {
                high = middle;
            }
        }
        return low - 1;
    }

    private function drawStretch(dc as Graphics.Dc, fill as Number, line as Number, snow as Number) as Void {
        var count = _x.size();
        dc.setColor(fill, Graphics.COLOR_TRANSPARENT);
        for (var from = 0; from < count - 1; from += CORNERS - 1) {
            var to = from + CORNERS - 1 < count ? from + CORNERS - 1 : count - 1;
            var corners = [[_x[from], _horizon]] as Array<Graphics.Point2D>;
            for (var i = from; i <= to; i++) {
                corners.add([_x[i], _y[i]]);
            }
            corners.add([_x[to], _horizon]);
            dc.fillPolygon(corners);
        }
        var colour = -1;
        for (var i = 1; i < count; i++) {
            var want = (_snow[i - 1] || _snow[i]) ? snow : line;
            if (want != colour) {
                colour = want;
                dc.setColor(colour, Graphics.COLOR_TRANSPARENT);
            }
            dc.drawLine(_x[i - 1], _y[i - 1], _x[i], _y[i]);
        }
    }

}
