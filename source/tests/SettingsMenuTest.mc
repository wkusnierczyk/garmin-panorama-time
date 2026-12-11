using Toybox.Application;
using Toybox.Test;

import Toybox.Lang;


// A watch face's tests cannot push a view, so About's row is checked to be there and its page in
// TextPageTest.
(:test)
class Changes {

    var count as Number = 0;

    function changed() as Void {
        count++;
    }

}


(:test)
class SettingsMenuTest {

    (:test)
    static function theMenuHasEverySettingThenAbout(logger as Test.Logger) as Boolean {
        for (var premium = 0; premium < 2; premium++) {
            var menu = new SettingsMenu(premium == 1);
            var n = Options.KEYS.size();
            for (var i = 0; i < n; i++) {
                var item = menu.getItem(i);
                Test.assertMessage(item != null && (item.getId() as String).equals(Options.KEYS[i]), Options.KEYS[i]);
            }
            var last = menu.getItem(n);
            Test.assertMessage(last != null && (last.getId() as String).equals(About.ID), "About is last");
            Test.assertMessage(menu.getItem(n + 1) == null, "and nothing follows it");
        }
        return true;
    }

    (:test)
    static function litesRowsAreMarkedAndInert(logger as Test.Logger) as Boolean {
        var menu = new SettingsMenu(false);
        var changes = new Changes();
        var delegate = new SettingsMenuDelegate(menu, false, changes.method(:changed));
        for (var i = 0; i < Options.KEYS.size(); i++) {
            var item = menu.getItem(i);
            if (item == null) {
                return false;
            }
            var label = item.getSubLabel() as String;
            Test.assertMessage(label.find(" · Premium") != null, label);
            delegate.onSelect(item);
            Test.assertEqual(item.getSubLabel() as String, label);
        }
        Test.assertEqual(menu.valueOf(Options.LAYERS), "Filled · Premium");
        Test.assertEqualMessage(changes.count, 0, "and the face is told of nothing");
        return true;
    }

    (:test :premium)
    static function selectStepsPremiumsRows(logger as Test.Logger) as Boolean {
        var menu = new SettingsMenu(true);
        var changes = new Changes();
        var delegate = new SettingsMenuDelegate(menu, true, changes.method(:changed));
        var key = Options.LAYERS;
        var before = Application.Properties.getValue(key);
        Application.Properties.setValue(key, 0);
        var item = menu.getItem(1);
        if (item == null) {
            return false;
        }
        delegate.onSelect(item);
        var label = item.getSubLabel() as String;
        var stored = Options.index(key);
        Application.Properties.setValue(key, before as Application.Properties.ValueType);
        Test.assertEqual(label, "Ridge lines");
        Test.assertEqual(stored, 1);
        Test.assertEqualMessage(changes.count, 1, "the face is told");
        return true;
    }

    // The app's own menu and callback, as the system uses them: a change on the phone while the
    // menu is open shows there, so that select steps from what is stored.
    (:test :premium)
    static function aChangeOnThePhoneShowsInTheOpenMenu(logger as Test.Logger) as Boolean {
        var app = Application.getApp() as App;
        var key = Options.LAYERS;
        var before = Application.Properties.getValue(key);
        Application.Properties.setValue(key, 0);
        var views = app.getSettingsView();
        var item = (views == null) ? null : (views[0] as SettingsMenu).getItem(1);
        if (item == null) {
            return false;
        }
        var first = item.getSubLabel() as String;
        Application.Properties.setValue(key, 1);
        app.onSettingsChanged();
        var second = item.getSubLabel() as String;
        Application.Properties.setValue(key, before as Application.Properties.ValueType);
        Test.assertEqual(first, "Filled");
        Test.assertEqual(second, "Ridge lines");
        return true;
    }

}
