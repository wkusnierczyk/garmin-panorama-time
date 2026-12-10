using Toybox.Application;
using Toybox.WatchUi;

import Toybox.Lang;


// The About page, the settings menu's last row, in both editions: the version installed and the
// commit it was built from, which make stamps into every build (STAMP in the Makefile), and the
// typefaces' credit. Select opens the typefaces' licence in full: the Ubuntu Font Licence asks
// that every copy of the font carry its copyright notice and the licence, so the build does.
module About {

    const ID = "about";

    function blocks() as Array<TextPage.Block> {
        return [
            text(TextPage.LABEL, Rez.Strings.AboutVersion), text(TextPage.VALUE, Rez.Strings.AppVersion),
            text(TextPage.LABEL, Rez.Strings.AboutBuild), text(TextPage.VALUE, Rez.Strings.AppCommit),
            text(TextPage.LABEL, Rez.Strings.AboutTerrain), text(TextPage.NOTE, Rez.Strings.AboutTerrainNote),
            text(TextPage.LABEL, Rez.Strings.AboutFont), text(TextPage.VALUE, Rez.Strings.AboutFontName),
            text(TextPage.NOTE, Rez.Strings.AboutFontCopyright), text(TextPage.NOTE, Rez.Strings.AboutFontTrademark),
            text(TextPage.LABEL, Rez.Strings.AboutLicence), text(TextPage.VALUE, Rez.Strings.AboutLicenceSelect)
        ] as Array<TextPage.Block>;
    }

    function text(kind as Number, id as ResourceId) as TextPage.Block {
        return [kind, Application.loadResource(id) as String];
    }

    // The licence, as tools/make-licence.py writes it from resources/fonts/UFL-Ubuntu.txt:
    // [1, text] for a heading, [0, text] for a paragraph.
    function licence() as Array<TextPage.Block> {
        var source = Application.loadResource(Rez.JsonData.Licence) as Array<[Number, String]>;
        var blocks = [] as Array<TextPage.Block>;
        for (var i = 0; i < source.size(); i++) {
            blocks.add([source[i][0] == 1 ? TextPage.LABEL : TextPage.NOTE, source[i][1]]);
        }
        return blocks;
    }

}


class AboutDelegate extends TextDelegate {

    function initialize(view as TextView) {
        TextDelegate.initialize(view);
    }

    function onSelect() as Boolean {
        var view = new TextView(About.licence());
        WatchUi.pushView(view, new TextDelegate(view), WatchUi.SLIDE_LEFT);
        return true;
    }

}
