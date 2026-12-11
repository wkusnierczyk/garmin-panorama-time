using Toybox.System;
using Toybox.Test;

import Toybox.Lang;


(:test)
class SceneTest {

    // No display mode is a MIP product.
    (:test)
    static function onMipTheWristDecides(logger as Test.Logger) as Boolean {
        Test.assertEqual(Scene.choose(null, false), Scene.HIGH_POWER);
        Test.assertEqual(Scene.choose(null, true), Scene.LOW_POWER);
        return true;
    }

    (:test)
    static function onAmoledBothSignalsMustSayAwake(logger as Test.Logger) as Boolean {
        if (!(System has :getDisplayMode)) {
            return true;
        }
        Test.assertEqual(Scene.choose(System.DISPLAY_MODE_HIGH_POWER, false), Scene.HIGH_POWER);
        Test.assertEqual(Scene.choose(System.DISPLAY_MODE_HIGH_POWER, true), Scene.ALWAYS_ON);
        Test.assertEqual(Scene.choose(System.DISPLAY_MODE_LOW_POWER, false), Scene.ALWAYS_ON);
        Test.assertEqual(Scene.choose(System.DISPLAY_MODE_LOW_POWER, true), Scene.ALWAYS_ON);
        Test.assertEqual(Scene.choose(System.DISPLAY_MODE_OFF, false), Scene.OFF);
        Test.assertEqual(Scene.choose(System.DISPLAY_MODE_OFF, true), Scene.OFF);
        return true;
    }

    // The bitmap is black where its own x + y is even. Placed, it leaves lit the pixels where
    // x + y + minute is even, and never starts right of the box.
    (:test)
    static function theCheckerboardSwapsEveryMinute(logger as Test.Logger) as Boolean {
        for (var x = 10; x < 12; x++) {
            for (var y = 20; y < 22; y++) {
                for (var now = 29000000; now < 29000002; now++) {
                    var left = Scene.checkerLeft(x, y, now);
                    Test.assertMessage(left == x || left == x - 1, "at the box or a pixel left of it");
                    var black = (x - left) % 2 == 0;
                    Test.assertEqualMessage(black, (x + y + now) % 2 == 1, "pixel " + x + ", " + y + " at " + now);
                }
            }
        }
        return true;
    }

}
