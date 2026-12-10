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
        var face = new Face(Options.settings(Edition.isPremium()));
        _face = face;
        return [face];
    }

    // The face's own settings on the watch, from the Customize menu.
    function getSettingsView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] or Null {
        var premium = Edition.isPremium();
        var menu = new SettingsMenu(premium);
        _menu = menu;
        return [menu, new SettingsMenuDelegate(menu, premium, method(:onSettingsChanged))];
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
