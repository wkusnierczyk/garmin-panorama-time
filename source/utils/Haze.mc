using Toybox.Math;

import Toybox.Lang;


// The colours distance gives (design/DESIGN.md section 6): each band's between a near one and a
// far one, by how much of its light the air between takes away.
class Haze {

    enum { DAYLIGHT, NIGHT }

    // The bands' representative distances, km: the geometric mean of their edges, the nearest
    // taken as 3 and the farthest as 220.
    static const DISTANCES = [4.2426f, 8.4853f, 15.4919f, 24.4949f, 36.7423f, 54.0833f, 76.4853f, 106.066f, 145.7738f, 193.3908f] as Array<Float>;
    private static const FILL = [[0x10151A, 0x687C92], [0x424E5C, 0x0A0D11]] as Array< Array<Number> >;
    private static const LINE = [[0x46525E, 0xCDDAE8], [0xCDDAE8, 0x34404E]] as Array< Array<Number> >;
    private static const SNOW = [[0xFFFFFF, 0xECF3FA], [0xFFFFFF, 0x6E7C8C]] as Array< Array<Number> >;

    var fill as Array<Number> = [] as Array<Number>;
    var line as Array<Number> = [] as Array<Number>;
    var snow as Array<Number> = [] as Array<Number>;
    // Nearer ridges are thicker: the share of the design's line width.
    var weight as Array<Float> = [] as Array<Float>;

    // shade is DAYLIGHT or NIGHT; length the haze distance, km.
    function initialize(shade as Number, length as Number) {
        for (var k = 0; k < DISTANCES.size(); k++) {
            var t = 1 - Math.pow(Math.E, -DISTANCES[k] / length).toFloat();
            fill.add(blend(FILL[shade], t));
            line.add(blend(LINE[shade], t));
            snow.add(blend(SNOW[shade], t));
            weight.add(1.25f - 0.5f * t);
        }
    }

    // Between two colours, t of the way, channel by channel.
    static function blend(ends as Array<Number>, t as Float) as Number {
        var colour = 0;
        for (var shift = 16; shift >= 0; shift -= 8) {
            var near = (ends[0] >> shift) & 0xFF;
            var far = (ends[1] >> shift) & 0xFF;
            colour |= (near + (far - near) * t + 0.5f).toNumber() << shift;
        }
        return colour;
    }

}
