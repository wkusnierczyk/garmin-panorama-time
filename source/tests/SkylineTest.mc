using Toybox.Test;

import Toybox.Lang;


// The watch's skyline against the simulator's, for the places in Golden.mc.
(:test)
class SkylineTest {

    static function skyline(place as Array<Number>) as Skyline {
        var skyline = new Skyline(place[0], place[1], place[2]);
        while (!skyline.step(50000)) {}
        return skyline;
    }

    // A band's byte in a direction, between its corners.
    static function valueAt(skyline as Skyline, band as Number, column as Number) as Number {
        var corners = skyline.corners[band];
        var count = corners.size();
        for (var i = 0; i < count; i++) {
            var from = Skyline.columnOf(corners[i]);
            var to = i + 1 < count ? Skyline.columnOf(corners[i + 1]) : Skyline.columnOf(corners[0]) + Skyline.COLUMNS;
            if (column == from) {
                return Skyline.valueOf(corners[i]);
            }
            if (column > from && column < to) {
                // No corner between: the ridge is level, or there is none.
                Test.assertEqual(Skyline.valueOf(corners[i]), Skyline.valueOf(corners[(i + 1) % count]));
                return Skyline.valueOf(corners[i]);
            }
        }
        return 0;
    }

    static function isSnowAt(skyline as Skyline, band as Number, column as Number) as Boolean {
        var corners = skyline.corners[band];
        for (var i = 0; i < corners.size(); i++) {
            if (Skyline.columnOf(corners[i]) == column) {
                return Skyline.isSnow(corners[i]);
            }
        }
        return false;
    }

    static function near(got as Float, want as Float, by as Float, what as String) as Void {
        if ((got - want).abs() > by) {
            Test.assertMessage(false, what + " is " + got + ", not " + want);
        }
    }

    static function matches(place as Array<Number>, eye as Number, range as Array<Float>, columns as Array<Number>, sky as Array<Float>,
            bands as Array<Number>, snow as Array<Number>, summits as Array<Number>, at as Array<Float>,
            picks as Array<Number>, logger as Test.Logger) as Boolean {
        var skyline = skyline(place);
        Test.assertEqualMessage(skyline.eye, eye, "the eye's height");
        // A byte's step, which every angle may be off by.
        var grain = skyline.angleOf(2) - skyline.angleOf(1);
        logger.debug("a step of " + grain + " degrees, " + skyline.summits.size() + " summits");
        near(skyline.base, range[0], grain, "the lowest angle");
        // The simulator looks every 0.1 degrees, and so can pass a top by half of that, on a slope
        // of at most one in two: its highest is up to 0.025 degrees under the summit's own.
        near(skyline.top, range[1] + 0.0125f, 0.0135f, "the highest angle");

        for (var i = 0; i < columns.size(); i++) {
            // The nearest band that reaches the skyline in this direction.
            var value = 0;
            var band = 0;
            for (var k = 0; k < Skyline.BANDS; k++) {
                if (valueAt(skyline, k, columns[i]) > value) {
                    value = valueAt(skyline, k, columns[i]);
                    band = k;
                }
            }
            near(skyline.angleOf(value), sky[i], grain, "the skyline at " + columns[i]);
            // Where two bands reach the same byte, the simulator's finer angles may pick the other.
            if (band != bands[i]) {
                Test.assertEqualMessage(valueAt(skyline, bands[i], columns[i]) >= value - 1, true, "the band at " + columns[i]);
            } else if (valueAt(skyline, band, (columns[i] + 1) % 720) != value && isSnowAt(skyline, band, columns[i]) != (snow[i] == 1)) {
                Test.assertMessage(false, "snow at " + columns[i]);
            }
        }

        for (var i = 0; i < summits.size(); i += 2) {
            var seen = null as Summit or Null;
            for (var j = 0; j < skyline.summits.size(); j++) {
                if (skyline.summits[j].index == summits[i]) {
                    seen = skyline.summits[j];
                }
            }
            if ((seen != null) != (summits[i + 1] == 1)) {
                Test.assertMessage(false, "summit " + summits[i] + (seen != null ? " should be hidden" : " should be seen"));
            }
            if (seen != null) {
                near(seen.bearing, at[3 * i / 2], 0.01f, "the bearing of summit " + summits[i]);
                near(seen.angle, at[3 * i / 2 + 1], 0.005f, "the angle of summit " + summits[i]);
                near(seen.distance, at[3 * i / 2 + 2], 10.0f, "the distance of summit " + summits[i]);
            }
        }

        for (var i = 0; i < picks.size(); i += 2) {
            var named = Label.pick(skyline.summits, picks[i].toFloat(), 70);
            Test.assertEqualMessage(named != null ? named.index : -1, picks[i + 1], "the summit named at " + picks[i]);
        }
        return true;
    }

    (:test)
    static function fromZumikonItIsTheSimulators(logger as Test.Logger) as Boolean {
        return matches(Golden.ZUMIKON_PLACE, Golden.ZUMIKON_EYE, Golden.ZUMIKON_RANGE, Golden.ZUMIKON_COLUMNS, Golden.ZUMIKON_SKY, Golden.ZUMIKON_BAND,
            Golden.ZUMIKON_SNOW, Golden.ZUMIKON_SUMMITS, Golden.ZUMIKON_AT, Golden.ZUMIKON_PICKS, logger);
    }

    // From a summit, with its own lower tops all round.
    (:test)
    static function fromRigiKulmItIsTheSimulators(logger as Test.Logger) as Boolean {
        return matches(Golden.RIGIKULM_PLACE, Golden.RIGIKULM_EYE, Golden.RIGIKULM_RANGE, Golden.RIGIKULM_COLUMNS, Golden.RIGIKULM_SKY, Golden.RIGIKULM_BAND,
            Golden.RIGIKULM_SNOW, Golden.RIGIKULM_SUMMITS, Golden.RIGIKULM_AT, Golden.RIGIKULM_PICKS, logger);
    }

    (:test)
    static function fromSaentisItIsTheSimulators(logger as Test.Logger) as Boolean {
        return matches(Golden.SANTIS_PLACE, Golden.SANTIS_EYE, Golden.SANTIS_RANGE, Golden.SANTIS_COLUMNS, Golden.SANTIS_SKY, Golden.SANTIS_BAND,
            Golden.SANTIS_SNOW, Golden.SANTIS_SUMMITS, Golden.SANTIS_AT, Golden.SANTIS_PICKS, logger);
    }

    // In a valley that the cones' feet fill: the eye is raised to the model's ground.
    (:test)
    static function fromGlarusItIsTheSimulators(logger as Test.Logger) as Boolean {
        return matches(Golden.GLARUS_PLACE, Golden.GLARUS_EYE, Golden.GLARUS_RANGE, Golden.GLARUS_COLUMNS, Golden.GLARUS_SKY, Golden.GLARUS_BAND,
            Golden.GLARUS_SNOW, Golden.GLARUS_SUMMITS, Golden.GLARUS_AT, Golden.GLARUS_PICKS, logger);
    }

    // A fix from Rigi Kulm with no height, or with the valley's: from the ground either way, not
    // from inside the mountain.
    (:test)
    static function theEyeIsNeverInsideTheMountain(logger as Test.Logger) as Boolean {
        var heights = [null, 420] as Array<Number or Null>;
        for (var i = 0; i < heights.size(); i++) {
            var skyline = new Skyline(Golden.RIGIKULM_PLACE[0], Golden.RIGIKULM_PLACE[1], heights[i]);
            while (!skyline.step(50000)) {}
            Test.assertMessage(skyline.eye > 1780 && skyline.eye < 1800, "the eye at " + skyline.eye);
            Test.assertMessage(skyline.summits.size() > 40, skyline.summits.size() + " summits");
        }
        return true;
    }

    // So high that no summit rises above the plain's horizon, but they are there.
    (:test)
    static function fromAnAeroplaneTheSummitsAreStillKnown(logger as Test.Logger) as Boolean {
        var skyline = skyline([4690000, 860000, 10600] as Array<Number>);
        Test.assertMessage(!skyline.isEmpty(), "known");
        near(skyline.top - skyline.base, 1.0f, 0.001f, "the least range");
        return true;
    }

    // A summit stands as high in the bands as it does by itself: no top is lost between two
    // directions, so the marker sits on the ridge.
    (:test)
    static function everySummitSeenReachesTheSkyline(logger as Test.Logger) as Boolean {
        var skyline = skyline(Golden.ZUMIKON_PLACE);
        var grain = skyline.angleOf(2) - skyline.angleOf(1);
        for (var i = 0; i < skyline.summits.size(); i++) {
            var summit = skyline.summits[i];
            var column = (summit.bearing * 2 + 0.5f).toNumber() % Skyline.COLUMNS;
            var value = 0;
            for (var k = 0; k < Skyline.BANDS; k++) {
                var here = valueAt(skyline, k, column);
                value = here > value ? here : value;
            }
            if (skyline.angleOf(value) < summit.angle - grain) {
                Test.assertMessage(false, "summit " + summit.index + " stands above the ridge");
            }
        }
        return true;
    }

    // Kansas: no known mountain within 260 km.
    (:test)
    static function farFromEveryMountainItIsEmpty(logger as Test.Logger) as Boolean {
        var skyline = skyline([3885000, -9480000, 300] as Array<Number>);
        Test.assertMessage(skyline.isEmpty(), "empty");
        Test.assertEqual(skyline.summits.size(), 0);
        return true;
    }

}
