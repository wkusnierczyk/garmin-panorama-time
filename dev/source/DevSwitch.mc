using Toybox.Application.Storage;

import Toybox.Lang;


// The development build's two switches, kept in storage: they are on no phone screen.
module DevSwitch {

    const PREMIUM = "devPremium";
    const FIGURES = "devFigures";

    function isOn(key as String) as Boolean {
        var value = Storage.getValue(key);
        // Both start on: the figures are what the build is for.
        return !(value instanceof Lang.Boolean) || value;
    }

    function turn(key as String) as Void {
        Storage.setValue(key, !isOn(key));
    }

}
