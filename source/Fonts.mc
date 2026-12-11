using Toybox.Graphics;
using Toybox.WatchUi;

import Toybox.Lang;


// The face's bitmap fonts (docs/fonts.md), loaded when the face first draws.
class Fonts {

    var hours as Graphics.FontType;
    var minutes as Graphics.FontType;
    var name as Graphics.FontType;
    var small as Graphics.FontType;
    var heading as Graphics.FontType;
    var data as Graphics.FontType;

    function initialize() {
        hours = WatchUi.loadResource(Rez.Fonts.Hours) as Graphics.FontType;
        minutes = WatchUi.loadResource(Rez.Fonts.Minutes) as Graphics.FontType;
        name = WatchUi.loadResource(Rez.Fonts.Name) as Graphics.FontType;
        small = WatchUi.loadResource(Rez.Fonts.Small) as Graphics.FontType;
        heading = WatchUi.loadResource(Rez.Fonts.Heading) as Graphics.FontType;
        data = WatchUi.loadResource(Rez.Fonts.Data) as Graphics.FontType;
    }

}
