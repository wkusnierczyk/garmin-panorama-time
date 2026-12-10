using Toybox.Graphics;
using Toybox.Math;

import Toybox.Lang;


// Text laid out on a round screen: a column that stands in a window from 15 % to 85 % of the
// height, as wide as the screen is at the window's edges less a margin, so that no line in the
// window is cut by the bezel. Text taller than the window scrolls; shorter text is centred.
module TextPage {

    // What a block is: a grey label, a white value, or a light grey paragraph.
    enum {
        LABEL,
        VALUE,
        NOTE
    }

    typedef Block as [Number, String];

    const WINDOW = 0.15;
    const MARGIN = 0.04;

    function fontOf(kind as Number) as Graphics.FontDefinition {
        return (kind == VALUE) ? Graphics.FONT_TINY : Graphics.FONT_XTINY;
    }

    function colourOf(kind as Number) as Number {
        return (kind == VALUE) ? 0xFFFFFF : ((kind == LABEL) ? 0x7F7F7F : 0xBFBFBF);
    }

    class Page {

        var top as Number;
        var bottom as Number;
        var column as Number;
        // Each line: what it is, its text and its top from the text's.
        var lines as Array<[Number, String, Number]> = [] as Array<[Number, String, Number]>;
        var height as Number = 0;
        // A page's turn: the window less a line, so that the last line in view stays in view.
        var step as Number;
        private var _centre as Number;

        // Measured with dc, which may be smaller than the screen.
        function initialize(dc as Graphics.Dc, size as Number, blocks as Array<Block>) {
            _centre = size / 2;
            top = Math.round(size * WINDOW).toNumber();
            bottom = size - top;
            var r = size / 2.0;
            var dy = r - top;
            column = (2 * (Math.sqrt(r * r - dy * dy) - size * MARGIN)).toNumber();
            var line = dc.getFontHeight(Graphics.FONT_XTINY);
            step = (bottom - top) / line * line - line;
            for (var i = 0; i < blocks.size(); i++) {
                var kind = blocks[i][0];
                // Half a line before a label, and between paragraphs.
                if (i > 0 && (kind == LABEL || (kind == NOTE && blocks[i - 1][0] == NOTE))) {
                    height += line / 2;
                }
                var wrapped = wrap(dc, fontOf(kind), blocks[i][1], column);
                for (var j = 0; j < wrapped.size(); j++) {
                    lines.add([kind, wrapped[j], height]);
                    height += dc.getFontHeight(fontOf(kind));
                }
            }
        }

        // The furthest the text scrolls: none when it fits.
        function most() as Number {
            return (height > bottom - top) ? height - (bottom - top) : 0;
        }

        function clamp(scroll as Number) as Number {
            return (scroll < 0) ? 0 : ((scroll > most()) ? most() : scroll);
        }

        function draw(dc as Graphics.Dc, scroll as Number) as Void {
            var y0 = (most() > 0) ? top - clamp(scroll) : top + (bottom - top - height) / 2;
            dc.setClip(0, top, 2 * _centre, bottom - top);
            for (var i = 0; i < lines.size(); i++) {
                var font = fontOf(lines[i][0]);
                var y = y0 + lines[i][2];
                if (y < bottom && y + dc.getFontHeight(font) > top) {
                    dc.setColor(colourOf(lines[i][0]), Graphics.COLOR_TRANSPARENT);
                    dc.drawText(_centre, y, font, lines[i][1], Graphics.TEXT_JUSTIFY_CENTER);
                }
            }
            dc.clearClip();
            // Triangles where there is more.
            var a = Math.round(_centre * 0.06).toNumber();
            dc.setColor(0x7F7F7F, Graphics.COLOR_TRANSPARENT);
            if (clamp(scroll) > 0) {
                dc.fillPolygon([[_centre - a, top - a], [_centre + a, top - a], [_centre, top - 2 * a]]);
            }
            if (clamp(scroll) < most()) {
                dc.fillPolygon([[_centre - a, bottom + a], [_centre + a, bottom + a], [_centre, bottom + 2 * a]]);
            }
        }

    }

    // text in lines no wider than width: greedily, a word at a time; a word too wide on its own (a
    // web address) after its last / or . that fits.
    function wrap(dc as Graphics.Dc, font as Graphics.FontType, text as String, width as Number) as Array<String> {
        var lines = [] as Array<String>;
        var line = "";
        var rest = text;
        while (rest.length() > 0) {
            var space = rest.find(" ");
            var word = (space == null) ? rest : rest.substring(0, space) as String;
            rest = (space == null) ? "" : rest.substring(space + 1, rest.length()) as String;
            var joined = line.equals("") ? word : line + " " + word;
            if (dc.getTextWidthInPixels(joined, font) <= width) {
                line = joined;
                continue;
            }
            if (!line.equals("")) {
                lines.add(line);
            }
            while (dc.getTextWidthInPixels(word, font) > width) {
                var cut = cutOf(dc, font, word, width);
                if (cut == 0) {
                    break;
                }
                lines.add(word.substring(0, cut) as String);
                word = word.substring(cut, word.length()) as String;
            }
            line = word;
        }
        if (!line.equals("")) {
            lines.add(line);
        }
        return lines;
    }

    function cutOf(dc as Graphics.Dc, font as Graphics.FontType, word as String, width as Number) as Number {
        var chars = word.toCharArray();
        for (var i = chars.size() - 1; i > 0; i--) {
            if ((chars[i - 1] == '/' || chars[i - 1] == '.')
                && dc.getTextWidthInPixels(word.substring(0, i) as String, font) <= width) {
                return i;
            }
        }
        return 0;
    }

}
