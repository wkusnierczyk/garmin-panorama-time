using Toybox.Test;

import Toybox.Lang;


(:test)
class UtilsTest {

    static function near(got as Float, want as Float) as Void {
        Test.assertMessage((got - want).abs() < 0.001, "got " + got + ", not " + want);
    }

    (:test)
    static function anglesWrap(logger as Test.Logger) as Boolean {
        near(Geo.norm(-10.0f), 350.0f);
        near(Geo.norm(360.0f), 0.0f);
        near(Geo.norm(725.5f), 5.5f);
        near(Geo.turn(10.0f, 350.0f), 20.0f);
        near(Geo.turn(350.0f, 10.0f), -20.0f);
        near(Geo.turn(90.0f, 90.0f), 0.0f);
        return true;
    }

    // Zumikon to the Uetliberg, 10.2 km by the simulator's formula.
    (:test)
    static function distancesNearby(logger as Test.Logger) as Boolean {
        var metres = Geo.apart(4733100, 862400, 4734960, 849170);
        Test.assertMessage(metres > 10150 && metres < 10250, "got " + metres);
        return true;
    }

    (:test)
    static function theBandsColoursAreTheSimulators(logger as Test.Logger) as Boolean {
        var lengths = [15, 50, 200] as Array<Number>;
        var at = 0;
        for (var shade = Haze.DAYLIGHT; shade <= Haze.NIGHT; shade++) {
            for (var i = 0; i < lengths.size(); i++) {
                var haze = new Haze(shade, lengths[i]);
                for (var band = 0; band < Skyline.BANDS; band++) {
                    same(haze.fill[band], Golden.COLOURS[at], "fill " + band);
                    same(haze.line[band], Golden.COLOURS[at + 1], "line " + band);
                    same(haze.snow[band], Golden.COLOURS[at + 2], "snow " + band);
                    at += 3;
                }
            }
        }
        Test.assertEqual(at, Golden.COLOURS.size());
        return true;
    }

    // To one step a channel: the simulator rounds in 64 bits.
    static function same(got as Number, want as Number, what as String) as Void {
        for (var shift = 0; shift <= 16; shift += 8) {
            if ((((got >> shift) & 0xFF) - ((want >> shift) & 0xFF)).abs() > 1) {
                Test.assertMessage(false, what + " is " + got.format("%06X") + ", not " + want.format("%06X"));
            }
        }
    }

    (:test)
    static function theCompassReadsItsPointAndThreeDigits(logger as Test.Logger) as Boolean {
        Test.assertEqual(Compass.readout(150.0f), "SSE 150°");
        Test.assertEqual(Compass.readout(0.0f), "N 000°");
        Test.assertEqual(Compass.readout(359.7f), "N 000°");
        Test.assertEqual(Compass.readout(7.2f), "N 007°");
        Test.assertEqual(Compass.letters(0), "N");
        Test.assertEqual(Compass.letters(135), "SE");
        Test.assertEqual(Compass.letters(315), "NW");
        return true;
    }

    (:test)
    static function hoursHaveTwoDigitsEitherWay(logger as Test.Logger) as Boolean {
        Test.assertEqual(Clock.hour(0, true), "00");
        Test.assertEqual(Clock.hour(13, true), "13");
        Test.assertEqual(Clock.hour(0, false), "12");
        Test.assertEqual(Clock.hour(9, false), "09");
        Test.assertEqual(Clock.hour(12, false), "12");
        Test.assertEqual(Clock.hour(13, false), "01");
        Test.assertEqual(Clock.hour(23, false), "11");
        Test.assertEqual(Clock.date(5, 12, 11), "THU 12 NOV");
        return true;
    }

    (:test)
    static function aSummitsDataHasADecimalWhenNear(logger as Test.Logger) as Boolean {
        Test.assertEqual(Label.data(new Summit(0, 1, 0.0f, 0.0f, 53200.0f, 2717)), "2717 m · 53 km");
        Test.assertEqual(Label.data(new Summit(0, 1, 0.0f, 0.0f, 9940.0f, 870)), "870 m · 9.9 km");
        return true;
    }

    // Garmin's values for "no place": both at 180 degrees, or both 0.
    (:test)
    static function noPlaceIsTold(logger as Test.Logger) as Boolean {
        Test.assertMessage(Place.isReal(47.331, 8.624), "Zumikon");
        Test.assertMessage(Place.isReal(0.0, 8.624), "the equator");
        Test.assertMessage(!Place.isReal(179.9999, 179.9999), "180");
        Test.assertMessage(!Place.isReal(0.0, 0.0), "0");
        return true;
    }

    (:test)
    static function aNewSkylineAfterAKilometreOrAHundredMetres(logger as Test.Logger) as Boolean {
        var here = new Place(4733100, 862400, 660, 0);
        Test.assertMessage(!here.isAwayFrom(4733100, 862400, 660), "here");
        Test.assertMessage(!here.isAwayFrom(4733900, 862400, 600), "890 m away, 60 m down");
        Test.assertMessage(here.isAwayFrom(4734100, 862400, 660), "1,110 m away");
        Test.assertMessage(here.isAwayFrom(4733100, 862400, 500), "160 m down");
        here.height = null;
        Test.assertMessage(!here.isAwayFrom(4733100, 862400, 500), "a height it does not know");
        here.height = 660;
        Test.assertMessage(here.isAwayFrom(4733100, 862400, null), "a height known only now");
        return true;
    }

    (:test)
    static function onlyANewPlaceIsKept(logger as Test.Logger) as Boolean {
        var kept = new Place(4733100, 862400, 660, 1000000);
        Test.assertMessage(!kept.isOlderThan(new Place(4733110, 862410, 665, 1000001)), "a second later");
        Test.assertMessage(kept.isOlderThan(new Place(4733110, 862410, 665, 1000700)), "ten minutes later");
        Test.assertMessage(kept.isOlderThan(new Place(4733110, 862410, 665, 900000)), "a day before: the watch's word");
        Test.assertMessage(kept.isOlderThan(new Place(4733300, 862400, 660, 1000001)), "220 m away");
        Test.assertMessage(kept.isOlderThan(new Place(4733100, 862400, 680, 1000001)), "20 m up");
        Test.assertMessage(!kept.isOlderThan(new Place(4733100, 862400, null, null)), "nothing known of it");
        return true;
    }

    (:test)
    static function anOldPlaceSaysSo(logger as Test.Logger) as Boolean {
        var place = new Place(4733100, 862400, 660, 1000000);
        Test.assertMessage(place.age(1000000 + 5 * 3600) == null, "5 h is fresh");
        Test.assertEqual(place.age(1000000 + 14 * 3600) as String, "position 14 h old");
        Test.assertEqual(place.age(1000000 + 75 * 3600) as String, "position 3 d old");
        place.when = null;
        Test.assertEqual(place.age(1000000) as String, "position age unknown");
        return true;
    }

    // The widest text the label may hold stays on the screen either side.
    (:test)
    static function theLabelStaysOnTheScreen(logger as Test.Logger) as Boolean {
        Test.assertEqual(Layout.labelCentre(208, 200, 416), 208);
        var left = Layout.labelCentre(10, 200, 416);
        var right = Layout.labelCentre(400, 200, 416);
        Test.assertMessage(left > 100 && left < 130, "left " + left);
        Test.assertEqual(left + right, 416);
        return true;
    }

}
