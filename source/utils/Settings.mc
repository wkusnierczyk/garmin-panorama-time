import Toybox.Lang;


// What the wearer can choose (design/DESIGN.md section 14), at the design's defaults.
class Settings {

    // Field of view, degrees.
    var view as Number = 70;
    // Bands filled, or only their ridges drawn.
    var filled as Boolean = true;
    var shade as Number = Haze.DAYLIGHT;
    // Haze distance, km.
    var haze as Number = 50;
    // The summits that are not named, as dots.
    var dots as Boolean = true;

}
