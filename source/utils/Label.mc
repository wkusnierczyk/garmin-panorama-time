import Toybox.Lang;


// Which summit is named, and what is said of it (design/DESIGN.md section 7).
module Label {

    // The summit ahead, or null: a major or notable one close to the heading, else any a little
    // farther off it. A lower tier counts as so many degrees farther.
    //
    // This is the design's first rule, and KNOWINGLY TOO CONFIDENT (section 11): the heading is
    // usually off by more than neighbouring summits are apart. Its replacement is section 15's
    // first open question, and belongs here.
    function pick(summits as Array<Summit>, heading as Float, view as Number) as Summit or Null {
        var best = nearest(summits, heading, view * 0.09f, 2, 1.0f);
        return best != null ? best : nearest(summits, heading, view * 0.25f, 3, 1.5f);
    }

    function nearest(summits as Array<Summit>, heading as Float, within as Float, lowestTier as Number, penalty as Float) as Summit or Null {
        var best = null as Summit or Null;
        var bestScore = 1000.0f;
        for (var i = 0; i < summits.size(); i++) {
            var summit = summits[i];
            var off = Geo.turn(summit.bearing, heading).abs();
            var score = off + (summit.tier - 1) * penalty;
            if (summit.tier <= lowestTier && off <= within && score < bestScore) {
                best = summit;
                bestScore = score;
            }
        }
        return best;
    }

    // "2717 m · 53 km", with a decimal under 10 km.
    function data(summit as Summit) as String {
        var km = summit.distance / 1000;
        return summit.height + " m · " + (summit.distance < 10000 ? km.format("%.1f") : km.format("%.0f")) + " km";
    }

}
