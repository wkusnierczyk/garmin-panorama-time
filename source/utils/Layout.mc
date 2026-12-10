using Toybox.Math;

import Toybox.Lang;


// The design's places and sizes, shares of the screen's width, in whole pixels
// (design/DESIGN.md section 3).
module Layout {

    function px(share as Float, size as Number) as Number {
        return Math.round(share * size).toNumber();
    }

    // For what must be seen however small the screen.
    function atLeast(least as Number, share as Float, size as Number) as Number {
        var pixels = px(share, size);
        return pixels < least ? least : pixels;
    }

    // A circle's radius: one of r pixels is 2r + 1 wide.
    function radius(least as Number, share as Float, size as Number) as Number {
        var pixels = Math.round(share * size - 0.5f).toNumber();
        return pixels < least ? least : pixels;
    }

    function horizon(size as Number) as Number {
        return px(0.715f, size);
    }

    // Where a text so wide is centred to point at x: there, or as near as keeps it on the round
    // screen, 0.03 from the edge at the height of the summit's name.
    function labelCentre(x as Number, width as Number, size as Number) as Number {
        var half = size / 2.0f;
        var up = 0.39f * size - half;
        var room = Math.sqrt(half * half - up * up) - width / 2.0f - 0.03f * size;
        if (x < half - room) {
            return Math.round(half - room).toNumber();
        }
        return x > half + room ? Math.round(half + room).toNumber() : x;
    }

}
