using Toybox.Graphics;
using Toybox.System;
using Toybox.Test;

import Toybox.Lang;


(:test)
class FiguresTest {

    (:test)
    static function aWakeIsFollowedFromItsFirstHeading(logger as Test.Logger) as Boolean {
        var figures = new Figures(false);
        figures.update(1000, 1030, Scene.ALWAYS_ON, 90.0f, false, false);
        figures.update(5000, 5050, Scene.HIGH_POWER, 90.0f, true, false);
        figures.update(5070, 5100, Scene.HIGH_POWER, 90.2f, true, false);
        figures.update(5120, 5160, Scene.HIGH_POWER, 120.0f, false, false);
        figures.update(7000, 7020, Scene.HIGH_POWER, null, false, false);
        Test.assertEqual(figures.updates[0], 4);
        Test.assertEqual(figures.updates[1], 1);
        Test.assertEqual(figures.blank[0], 1);
        Test.assertEqual(figures.turned[0], 1);
        Test.assertEqual(figures.first as Float, 90.0f);
        Test.assertEqual(figures.movedAfter as Number, 120);
        Test.assertEqual(figures.between, 50);
        Test.assertEqual(figures.longest, 50);
        // The display goes off with no always-on update before it: the next is a wake all the same.
        figures.update(8000, 8020, Scene.OFF, null, false, false);
        Test.assertEqual(figures.updates[0] + figures.updates[1], 5);
        figures.update(9000, 9020, Scene.HIGH_POWER, 200.0f, false, false);
        Test.assertEqual(figures.first as Float, 200.0f);
        Test.assertMessage(figures.movedAfter == null, "not moved yet");
        return true;
    }

    // A skyline begun before the wrist went down and finished after: the time between is not its.
    (:test)
    static function aSkylineCountsItsOwnUpdatesAndTimeAwake(logger as Test.Logger) as Boolean {
        var figures = new Figures(false);
        figures.update(1000, 1030, Scene.HIGH_POWER, 90.0f, true, false);
        figures.update(1060, 1100, Scene.HIGH_POWER, 90.0f, true, false);
        figures.update(60000, 60010, Scene.ALWAYS_ON, 90.0f, false, false);
        figures.update(90000, 90050, Scene.HIGH_POWER, 90.0f, true, false);
        Test.assertEqualMessage(figures.slices, 0, "not finished");
        figures.update(90070, 90090, Scene.HIGH_POWER, 90.0f, true, true);
        Test.assertEqual(figures.slices, 4);
        Test.assertEqual(figures.sliced, 100 + 90);
        return true;
    }

    // Every line whole inside the circle, with the counts and times at their longest: the figures
    // come back as photographs.
    (:test)
    static function theFiguresFitTheScreen(logger as Test.Logger) as Boolean {
        var figures = new Figures(false);
        figures.between = 9999;
        figures.slices = 99;
        figures.sliced = 99999;
        figures.longest = 9999;
        figures.took = 9999;
        figures.updates = [9999, 9999] as Array<Number>;
        figures.blank = [9999, 9999] as Array<Number>;
        figures.turned = [9999, 9999] as Array<Number>;
        var dc = TextPageTest.dc();
        var lines = figures.lines();
        var size = System.getDeviceSettings().screenWidth;
        var step = dc.getFontHeight(Graphics.FONT_XTINY);
        var top = (size - lines.size() * step) / 2;
        for (var i = 0; i < lines.size(); i++) {
            logger.debug(lines[i]);
            var up = size / 2.0f - (i < lines.size() / 2 ? top + i * step : size - top - (i + 1) * step);
            var half = dc.getTextWidthInPixels(lines[i], Graphics.FONT_XTINY) / 2.0f;
            Test.assertMessage(half * half + up * up < size * size / 4.0f, "too wide: " + lines[i]);
        }
        return true;
    }

}
