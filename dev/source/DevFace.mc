using Toybox.Graphics;
using Toybox.System;

import Toybox.Lang;


// The face, measured, with the figures in its place while their switch is on: to be photographed.
// Always-on is the face's own either way.
class DevFace extends Face {

    private var _figures as Figures = new Figures(true);

    function initialize(settings as Settings) {
        Face.initialize(settings);
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var start = System.getTimer();
        var before = _coming != null;
        Face.onUpdate(dc);
        var scene = Now.scene(_asleep);
        // The work on a skyline goes on while awake alone.
        var after = _coming != null;
        _figures.update(start, System.getTimer(), scene, Now.heading(), scene == Scene.HIGH_POWER && (before || after), before && !after);
        if (scene == Scene.HIGH_POWER && DevSwitch.isOn(DevSwitch.FIGURES)) {
            show(dc);
        }
    }

    function show(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        var lines = _figures.lines();
        var font = Graphics.FONT_XTINY;
        var step = dc.getFontHeight(font);
        var top = (dc.getHeight() - lines.size() * step) / 2;
        for (var i = 0; i < lines.size(); i++) {
            dc.drawText(dc.getWidth() / 2, top + i * step, font, lines[i], Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

}
