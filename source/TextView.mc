using Toybox.Graphics;
using Toybox.WatchUi;

import Toybox.Lang;


// A page of text that up, down and swipes scroll: About, and the licence. TextPage lays it out.
class TextView extends WatchUi.View {

    private var _blocks as Array<TextPage.Block>;
    private var _page as TextPage.Page? = null;
    private var _scroll as Number = 0;

    function initialize(blocks as Array<TextPage.Block>) {
        View.initialize();
        _blocks = blocks;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var page = _page;
        if (page == null) {
            page = new TextPage.Page(dc, dc.getWidth(), _blocks);
            _page = page;
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        page.draw(dc, _scroll);
    }

    // Turns the page, +1 down or -1 up.
    function turn(pages as Number) as Void {
        var page = _page;
        if (page != null) {
            _scroll = page.clamp(_scroll + pages * page.step);
            WatchUi.requestUpdate();
        }
    }

}


class TextDelegate extends WatchUi.BehaviorDelegate {

    private var _view as TextView;

    function initialize(view as TextView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onNextPage() as Boolean {
        _view.turn(1);
        return true;
    }

    function onPreviousPage() as Boolean {
        _view.turn(-1);
        return true;
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

}
