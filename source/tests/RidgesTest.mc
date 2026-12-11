using Toybox.Graphics;
using Toybox.System;
using Toybox.Test;

import Toybox.Lang;


(:test)
class RidgesTest {

    // Every way the face can look, at the narrowest, the usual and the widest view: fillPolygon
    // throws past 64 points, and a corner missed at north would index out of its band.
    (:test)
    static function everyHeadingDraws(logger as Test.Logger) as Boolean {
        var size = System.getDeviceSettings().screenWidth;
        var bitmap = Graphics.createBufferedBitmap({ :width => size, :height => size }).get() as Graphics.BufferedBitmap;
        var dc = bitmap.getDc();
        var skyline = SkylineTest.skyline(Golden.SANTIS_PLACE);
        var haze = new Haze(Haze.DAYLIGHT, 50);
        var ridges = new Ridges(size);
        var views = [30, 70, 120] as Array<Number>;
        for (var i = 0; i < views.size(); i++) {
            for (var heading = 0.0f; heading < 360; heading += 12.3f) {
                ridges.draw(dc, skyline, haze, heading, views[i], i % 2 == 0, 0.0026f);
            }
        }
        return true;
    }

    // The highest of the skyline reaches the panorama's top, and the lowest all but the horizon.
    (:test)
    static function theSkylineFillsThePanorama(logger as Test.Logger) as Boolean {
        var skyline = SkylineTest.skyline(Golden.ZUMIKON_PLACE);
        var ridges = new Ridges(416);
        Test.assertEqual(ridges.yOf(skyline, skyline.top), 210);
        Test.assertEqual(ridges.yOf(skyline, skyline.base), 297);
        return true;
    }

}
