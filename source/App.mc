using Toybox.Application;
using Toybox.WatchUi;

import Toybox.Lang;


class App extends Application.AppBase {

    private var _face as Face? = null;
    // The settings menu, once opened: it shows a change made on the phone too.
    private var _menu as SettingsMenu? = null;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var face = newFace(Options.settings(Edition.isPremium()));
        _face = face;
        return [face];
    }

    // The face's own settings on the watch, from the Customize menu.
    function getSettingsView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] or Null {
        var premium = Edition.isPremium();
        var menu = newMenu(premium);
        _menu = menu;
        return [menu, newDelegate(menu, premium)];
    }

    (:store)
    private function newFace(settings as Settings) as Face {
        return new Face(settings);
    }

    (:store)
    private function newMenu(premium as Boolean) as SettingsMenu {
        return new SettingsMenu(premium);
    }

    (:store)
    private function newDelegate(menu as SettingsMenu, premium as Boolean) as SettingsMenuDelegate {
        return new SettingsMenuDelegate(menu, premium, method(:onSettingsChanged));
    }

    // The development build's: the face measured, and two more rows.
    (:dev)
    private function newFace(settings as Settings) as Face {
        return new DevFace(settings);
    }

    (:dev)
    private function newMenu(premium as Boolean) as SettingsMenu {
        return new DevMenu(premium);
    }

    (:dev)
    private function newDelegate(menu as SettingsMenu, premium as Boolean) as SettingsMenuDelegate {
        return new DevMenuDelegate(menu, premium, method(:onSettingsChanged));
    }

    // A setting changed, on the phone or in the menu above.
    function onSettingsChanged() as Void {
        var face = _face;
        if (face != null) {
            face.use(Options.settings(Edition.isPremium()));
        }
        var menu = _menu;
        if (menu != null) {
            menu.refresh();
        }
        WatchUi.requestUpdate();
    }

}
