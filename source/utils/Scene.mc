using Toybox.System;

import Toybox.Lang;


// Which scene onUpdate draws (design/DESIGN.md section 12.2), decided from what the watch reports
// and nothing else, so that it can be tested without a screen.
module Scene {

    enum {
        OFF,        // the display is off: nothing is drawn
        LOW_POWER,  // MIP with the wrist down
        ALWAYS_ON,  // the same on AMOLED, with the lit pixels swapped every minute
        HIGH_POWER  // the whole face
    }

    // displayMode is System.getDisplayMode(), or null on a product without that call; asleep is
    // the flag the sleep callbacks keep.
    //
    // - Only AMOLED products have the call, whatever the API level; calling it on a MIP one
    //   crashes the face (wkusnierczyk/garmin-climber-time#56).
    // - onUpdate is called while the display is off, and what it draws is shown, all night in
    //   sleep mode (wkusnierczyk/garmin-matrix-time#212): so nothing.
    // - On AMOLED, high power only when BOTH signals say so. The flag alone lags: onUpdate comes
    //   in always-on before onEnterSleep, and a scene too bright there has the burn-in protector
    //   shut the screen off for good (wkusnierczyk/garmin-matrix-time#191).
    function choose(displayMode as System.DisplayMode or Null, asleep as Boolean) as Number {
        if (displayMode == null) {
            return asleep ? LOW_POWER : HIGH_POWER;
        }
        if (displayMode == System.DISPLAY_MODE_OFF) {
            return OFF;
        }
        return (asleep || displayMode != System.DISPLAY_MODE_HIGH_POWER) ? ALWAYS_ON : HIGH_POWER;
    }

    // The checkerboard bitmap's side, resources/drawables/checker.png.
    const CHECKER = 128;

    // Where the checkerboard bitmap goes to cover a box whose corner is x, y: at x, or a pixel
    // left of it. The bitmap is black where its own x + y is even; so placed, a screen pixel
    // stays lit only where x + y + minute is even, and no pixel two minutes running.
    function checkerLeft(x as Number, y as Number, minute as Number) as Number {
        return x - (x + y + minute + 1) % 2;
    }

}
