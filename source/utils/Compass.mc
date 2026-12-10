using Toybox.Math;

import Toybox.Lang;


// The compass ribbon's words.
module Compass {

    const POINTS = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"] as Array<String>;

    // "SSE 150°"
    function readout(heading as Float) as String {
        var point = Math.round(heading / 22.5f).toNumber() % 16;
        return POINTS[point] + " " + (Math.round(heading).toNumber() % 360).format("%03d") + "°";
    }

    // The letters at a multiple of 45 degrees.
    function letters(degrees as Number) as String {
        return POINTS[degrees / 45 * 2];
    }

}
