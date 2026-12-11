using Toybox.WatchUi;

import Toybox.Lang;


// The settings menu, with the development build's switches after About.
class DevMenu extends SettingsMenu {

    function initialize(premium as Boolean) {
        SettingsMenu.initialize(premium);
        addItem(new WatchUi.MenuItem("Figures", labelOf(DevSwitch.FIGURES), DevSwitch.FIGURES, null));
        addItem(new WatchUi.MenuItem("Edition", labelOf(DevSwitch.PREMIUM), DevSwitch.PREMIUM, null));
    }

    static function labelOf(key as String) as String {
        if (key.equals(DevSwitch.PREMIUM)) {
            // The rows above keep the edition they were made for.
            return (DevSwitch.isOn(key) ? "Premium" : "Lite") + ", on reopening";
        }
        return DevSwitch.isOn(key) ? "On" : "Off";
    }

}


class DevMenuDelegate extends SettingsMenuDelegate {

    private var _told as Method() as Void;

    function initialize(menu as SettingsMenu, premium as Boolean, changed as Method() as Void) {
        SettingsMenuDelegate.initialize(menu, premium, changed);
        _told = changed;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var key = item.getId() as String;
        if (key.equals(DevSwitch.FIGURES) || key.equals(DevSwitch.PREMIUM)) {
            DevSwitch.turn(key);
            item.setSubLabel(DevMenu.labelOf(key));
            _told.invoke();
            return;
        }
        SettingsMenuDelegate.onSelect(item);
    }

}
