using Toybox.Math;

import Toybox.Lang;


// Angles, and the earth's shape. Angles are degrees, distances and heights metres.
module Geo {

    const RADIANS = 0.017453293f;
    const DEGREES = 57.29578f;
    const EARTH = 6371000.0f;
    // How far the ground drops below the eye's level a metre away, per metre squared: the earth's
    // curve, less the refraction that bends light after it (k = 0.13, design/DESIGN.md 10.2).
    const DROP = 0.87f / (2 * EARTH);

    // 0 up to 360.
    function norm(angle as Float) as Float {
        var turned = angle - 360 * Math.floor(angle / 360);
        return turned >= 360 ? 0.0f : turned.toFloat();
    }

    // From b to a the shorter way, -180 to 180, for two angles from 0 to 360.
    function turn(a as Float, b as Float) as Float {
        var turned = a - b;
        if (turned > 180) {
            return turned - 360;
        }
        return turned < -180 ? turned + 360 : turned;
    }

    // Metres between two places near each other, given in 1e-5 degrees.
    function apart(lat1 as Number, lon1 as Number, lat2 as Number, lon2 as Number) as Float {
        var north = (lat2 - lat1) * 1e-5f * RADIANS;
        var east = (lon2 - lon1) * 1e-5f * RADIANS * Math.cos((lat1 + lat2) * 0.5e-5f * RADIANS);
        return (EARTH * Math.sqrt(north * north + east * east)).toFloat();
    }

}
