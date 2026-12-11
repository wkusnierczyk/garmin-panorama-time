using Toybox.Application;
using Toybox.WatchUi;

import Toybox.Lang;


// The face's settings on the watch, what getSettingsView() returns in both editions: the watch's
// own menu, a row per setting in Options' order, its value under its name, and About last. Select
// steps a setting to its next value.
//
// Lite has the same rows, each value marked as Premium's (Filled · Premium), and select does
// nothing there. They are plain rows: a Menu2 cannot dim one, and an icon displaces its text
// (wkusnierczyk/garmin-heartrate-time#82).
class SettingsMenu extends WatchUi.Menu2 {

    private var _premium as Boolean;

    function initialize(premium as Boolean) {
        Menu2.initialize({ :title => Application.loadResource(Rez.Strings.AppName) as String });
        _premium = premium;
        for (var i = 0; i < Options.KEYS.size(); i++) {
            var key = Options.KEYS[i];
            addItem(new WatchUi.MenuItem(Application.loadResource(Options.name(key)) as String, valueOf(key), key, null));
        }
        addItem(new WatchUi.MenuItem(Application.loadResource(Rez.Strings.About) as String,
            Application.loadResource(Rez.Strings.AboutSubLabel) as String, About.ID, null));
    }

    // What a row shows under its name: the value the face draws by, marked in Lite.
    function valueOf(key as String) as String {
        var index = _premium ? Options.index(key) : Options.fallback(key);
        var value = Application.loadResource(Options.labels(key)[index]) as String;
        return _premium ? value : Lang.format(Application.loadResource(Rez.Strings.PremiumValue) as String, [value]);
    }

    // Every row's value again, after any change: here, or on the phone while the menu is open.
    function refresh() as Void {
        for (var i = 0; i < Options.KEYS.size(); i++) {
            var item = getItem(i);
            if (item != null) {
                item.setSubLabel(valueOf(Options.KEYS[i]));
            }
        }
    }

}


class SettingsMenuDelegate extends WatchUi.Menu2InputDelegate {

    private var _menu as SettingsMenu;
    private var _premium as Boolean;
    private var _changed as Method() as Void;

    // changed is told of every change made here.
    function initialize(menu as SettingsMenu, premium as Boolean, changed as Method() as Void) {
        Menu2InputDelegate.initialize();
        _menu = menu;
        _premium = premium;
        _changed = changed;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var key = item.getId() as String;
        if (key.equals(About.ID)) {
            var view = new TextView(About.blocks());
            WatchUi.pushView(view, new AboutDelegate(view), WatchUi.SLIDE_LEFT);
            return;
        }
        if (_premium) {
            Options.step(key);
            _menu.refresh();
            // The system calls onSettingsChanged for a change from the phone; one made here is
            // passed on by hand.
            _changed.invoke();
        }
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

}
