import Toybox.Lang;


// A named summit that can be seen from where the watch is.
class Summit {

    // Its place in the summits' names and tiers (resources/terrain).
    var index as Number;
    // 1 major, 2 notable, 3 a local hill.
    var tier as Number;
    // Degrees from true north, degrees above the eye's level, metres.
    var bearing as Float;
    var angle as Float;
    var distance as Float;
    var height as Number;

    function initialize(index as Number, tier as Number, bearing as Float, angle as Float, distance as Float, height as Number) {
        self.index = index;
        self.tier = tier;
        self.bearing = bearing;
        self.angle = angle;
        self.distance = distance;
        self.height = height;
    }

}
