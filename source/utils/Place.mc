import Toybox.Lang;


// Where the watch last knew itself to be.
class Place {

    // 1e-5 degrees.
    var latitude as Number;
    var longitude as Number;
    // Its height, metres, or null if the watch does not say. Where the watch was then, not now: the
    // barometer's would put a fix from a summit, read in the valley, inside the mountain.
    var height as Number or Null;
    // When the watch knew it, seconds since the epoch, or null if it does not say.
    var when as Number or Null;

    function initialize(latitude as Number, longitude as Number, height as Number or Null, when as Number or Null) {
        self.latitude = latitude;
        self.longitude = longitude;
        self.height = height;
        self.when = when;
    }

    // Garmin's "no place" reads as 180 degrees either way, or as 0, 0.
    static function isReal(latitude as Decimal, longitude as Decimal) as Boolean {
        return latitude.abs() <= 90 && longitude.abs() < 179.999 && (latitude.abs() > 0.001 || longitude.abs() > 0.001);
    }

    // Whether a skyline worked out for another place will not do here: 1 km away, or 100 m up or
    // down, or without the height that is now known.
    function isAwayFrom(latitude as Number, longitude as Number, height as Number or Null) as Boolean {
        var here = self.height;
        return Geo.apart(self.latitude, self.longitude, latitude, longitude) > 1000
            || (here != null && (height == null || (here - height).abs() > 100));
    }

    // Whether a newer reading is worth keeping in its place: 100 m away, ten minutes off, or with a
    // height 10 m off. Each is written to storage, and a reading can come every second.
    function isOlderThan(newer as Place) as Boolean {
        var then = when;
        var now = newer.when;
        var height = newer.height;
        var known = self.height;
        return Geo.apart(latitude, longitude, newer.latitude, newer.longitude) > 100
            || (now != null && (then == null || (now - then).abs() > 600))
            || (height != null && (known == null || (height - known).abs() > 10));
    }

    // What to say of its age at a time, or null while it is fresh: a place a few hours old may be
    // another valley's (design/DESIGN.md section 12).
    function age(now as Number) as String or Null {
        var then = when;
        if (then == null) {
            return "position age unknown";
        }
        var hours = (now - then) / 3600;
        if (hours < 6) {
            return null;
        }
        return "position " + (hours < 48 ? hours + " h" : hours / 24 + " d") + " old";
    }

}
