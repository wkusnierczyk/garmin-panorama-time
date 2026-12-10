using Toybox.Application;
using Toybox.Graphics;
using Toybox.System;
using Toybox.Test;

import Toybox.Lang;


(:test)
class TextPageTest {

    static function size() as Number {
        return System.getDeviceSettings().screenWidth;
    }

    static function dc() as Graphics.Dc {
        var bitmap = Graphics.createBufferedBitmap({ :width => 64, :height => 64 }).get() as Graphics.BufferedBitmap;
        return bitmap.getDc();
    }

    static function unspaced(text as String) as String {
        var out = "";
        var chars = text.toCharArray();
        for (var i = 0; i < chars.size(); i++) {
            if (chars[i] != ' ') {
                out += chars[i];
            }
        }
        return out;
    }

    // Both pages, on this watch with its own fonts: no line is wider than the column, the column
    // fits the screen at the window's edges, and no word is lost in the wrapping.
    (:test)
    static function bothPagesFitAndLoseNothing(logger as Test.Logger) as Boolean {
        var dc = TextPageTest.dc();
        var pages = [About.blocks(), About.licence()] as Array<Array<TextPage.Block>>;
        for (var p = 0; p < pages.size(); p++) {
            var page = new TextPage.Page(dc, size(), pages[p]);
            var r = size() / 2.0;
            var dx = page.column / 2.0;
            var dy = r - page.top;
            Test.assertMessage(dx * dx + dy * dy <= r * r, "the column fits the glass");
            var line = 0;
            for (var b = 0; b < pages[p].size(); b++) {
                var want = unspaced(pages[p][b][1]);
                var got = "";
                while (got.length() < want.length() && line < page.lines.size()) {
                    var text = page.lines[line][1];
                    var width = dc.getTextWidthInPixels(text, TextPage.fontOf(page.lines[line][0]));
                    Test.assertMessage(width <= page.column, "too wide: " + text);
                    got += unspaced(text);
                    line++;
                }
                Test.assertEqualMessage(got, want, "block " + b);
            }
            Test.assertEqualMessage(line, page.lines.size(), "every line belongs to a block");
            logger.debug("page " + p + ": " + page.lines.size() + " lines, " + page.height + " px");
        }
        return true;
    }

    // Turning the page shows every line whole at some point, and stops at the ends.
    (:test)
    static function scrollingReachesEveryLine(logger as Test.Logger) as Boolean {
        var page = new TextPage.Page(TextPageTest.dc(), size(), About.licence());
        Test.assertMessage(page.step > 0 && page.most() > 0, "the licence scrolls");
        var seen = 0;
        for (var scroll = 0; ; scroll = page.clamp(scroll + page.step)) {
            while (seen < page.lines.size()
                && page.lines[seen][2] - scroll >= 0
                && page.lines[seen][2] - scroll + TextPageTest.dc().getFontHeight(Graphics.FONT_XTINY) <= page.bottom - page.top) {
                seen++;
            }
            page.draw(TextPageTest.dc(), scroll);
            if (scroll == page.most()) {
                break;
            }
        }
        Test.assertEqual(seen, page.lines.size());
        Test.assertEqual(page.clamp(-5), 0);
        Test.assertEqual(page.clamp(page.most() + 5), page.most());
        return true;
    }

    // make stamps the version and the commit into every build, this suite's included.
    (:test)
    static function theBuildIsStamped(logger as Test.Logger) as Boolean {
        var version = Application.loadResource(Rez.Strings.AppVersion) as String;
        var commit = Application.loadResource(Rez.Strings.AppCommit) as String;
        logger.debug(version + " " + commit);
        Test.assertMessage(!version.equals("Unknown") && version.find(".") != null, version);
        Test.assertMessage(!commit.equals("Unknown") && commit.length() >= 7, commit);
        return true;
    }

}
