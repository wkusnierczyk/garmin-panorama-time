using Toybox.Application.Properties;

import Toybox.Lang;


// The settings the wearer can change (design/DESIGN.md section 14.1): which there are and in which
// order, each one's values, and what is stored. Every value is kept as its index in the list of
// labels, a switch's as a boolean. The phone's screen (premium/resources-base/settings) lists the
// same settings with the same names and values, which tools/check-settings.py holds it to.
module Options {

    const VIEW = "view";
    const LAYERS = "layers";
    const SHADING = "shading";
    const HAZE = "haze";
    const DOTS = "dots";

    const KEYS = [VIEW, LAYERS, SHADING, HAZE, DOTS] as Array<String>;

    // What the indices of the view, in degrees, and of the haze, in km, stand for.
    const VIEWS = [40, 55, 70, 90, 120] as Array<Number>;
    const HAZES = [15, 30, 50, 100, 200] as Array<Number>;

    function isSwitch(key as String) as Boolean {
        return key.equals(DOTS);
    }

    // The setting's value when none is stored, or not one of its own: the design's default.
    function fallback(key as String) as Number {
        switch (key) {
            case VIEW: return 2;
            case HAZE: return 2;
            case DOTS: return 1;
        }
        return 0;
    }

    // The names of the setting's values, in order.
    function labels(key as String) as Array<ResourceId> {
        if (isSwitch(key)) {
            return [Rez.Strings.Off, Rez.Strings.On] as Array<ResourceId>;
        }
        switch (key) {
            case VIEW: return [Rez.Strings.View40, Rez.Strings.View55, Rez.Strings.View70, Rez.Strings.View90, Rez.Strings.View120] as Array<ResourceId>;
            case LAYERS: return [Rez.Strings.Filled, Rez.Strings.Ridges] as Array<ResourceId>;
            case SHADING: return [Rez.Strings.Daylight, Rez.Strings.Night] as Array<ResourceId>;
        }
        return [Rez.Strings.Haze15, Rez.Strings.Haze30, Rez.Strings.Haze50, Rez.Strings.Haze100, Rez.Strings.Haze200] as Array<ResourceId>;
    }

    function name(key as String) as ResourceId {
        switch (key) {
            case VIEW: return Rez.Strings.SettingView;
            case LAYERS: return Rez.Strings.SettingLayers;
            case SHADING: return Rez.Strings.SettingShading;
            case HAZE: return Rez.Strings.SettingHaze;
        }
        return Rez.Strings.SettingDots;
    }

    // The stored value's index. In Lite, which declares none of these properties, the default.
    function index(key as String) as Number {
        if (isSwitch(key)) {
            return PropertyUtils.getBoolean(key, fallback(key) == 1) ? 1 : 0;
        }
        return PropertyUtils.getChoice(key, fallback(key), labels(key).size());
    }

    // Steps the setting to its next value, after the last back to the first.
    function step(key as String) as Void {
        var next = (index(key) + 1) % labels(key).size();
        if (isSwitch(key)) {
            Properties.setValue(key, next == 1);
        } else {
            Properties.setValue(key, next);
        }
    }

    // What the face draws by: the stored settings in Premium, the defaults in Lite.
    function settings(premium as Boolean) as Settings {
        var s = new Settings();
        if (!premium) {
            return s;
        }
        s.view = VIEWS[index(VIEW)];
        s.filled = index(LAYERS) == 0;
        s.shade = index(SHADING);
        s.haze = HAZES[index(HAZE)];
        s.dots = index(DOTS) == 1;
        return s;
    }

}
