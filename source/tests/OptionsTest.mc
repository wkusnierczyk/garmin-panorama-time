using Toybox.Application.Properties;
using Toybox.Test;

import Toybox.Lang;


(:test)
class OptionsTest {

    // Premium at its defaults draws what Lite draws.
    (:test)
    static function theFallbacksAreTheDesignsDefaults(logger as Test.Logger) as Boolean {
        var s = new Settings();
        Test.assertEqual(Options.VIEWS[Options.fallback(Options.VIEW)], s.view);
        Test.assertEqual(Options.fallback(Options.LAYERS) == 0, s.filled);
        Test.assertEqual(Options.fallback(Options.SHADING), s.shade);
        Test.assertEqual(Options.HAZES[Options.fallback(Options.HAZE)], s.haze);
        Test.assertEqual(Options.fallback(Options.DOTS) == 1, s.dots);
        return true;
    }

    (:test :lite)
    static function liteHasNoneOfTheSettings(logger as Test.Logger) as Boolean {
        for (var i = 0; i < Options.KEYS.size(); i++) {
            var key = Options.KEYS[i];
            Test.assertEqualMessage(PropertyUtils.getPropertyElseDefault(key, "none"), "none", key);
            Test.assertEqualMessage(Options.index(key), Options.fallback(key), key);
        }
        return true;
    }

    // Every setting steps through each of its values and back, and what the face draws by follows.
    // The simulator keeps the property table across runs, so what was there is put back.
    (:test :premium)
    static function everySettingStepsThroughItsValues(logger as Test.Logger) as Boolean {
        for (var i = 0; i < Options.KEYS.size(); i++) {
            var key = Options.KEYS[i];
            var before = Properties.getValue(key);
            var first = Options.index(key);
            var n = Options.labels(key).size();
            for (var j = 1; j <= n; j++) {
                var last = drawnBy(Options.settings(true));
                Options.step(key);
                Test.assertEqualMessage(Options.index(key), (first + j) % n, key);
                Test.assertMessage(!drawnBy(Options.settings(true)).equals(last), key + " changes what is drawn");
            }
            Properties.setValue(key, before as Properties.ValueType);
        }
        return true;
    }

    static function drawnBy(s as Settings) as String {
        return s.view + " " + s.filled + " " + s.shade + " " + s.haze + " " + s.dots;
    }

}
