using Toybox.System;
using Toybox.Time;
using Toybox.Time.Gregorian;

import Toybox.Lang;


// The capture build's watch: source/Now.mc's functions, answered from Frame. Compiled through
// graphics.jungle alone, and never shipped. Only what the watch says is fixed: what is drawn is
// the face's own code, in the real simulator.
module Now {

    function clockTime() as System.ClockTime {
        var time = System.getClockTime();
        time.hour = (Frame.MOMENT / 3600) % 24;
        time.min = (Frame.MOMENT / 60) % 60;
        time.sec = Frame.MOMENT % 60;
        return time;
    }

    function is24Hour() as Boolean {
        return Frame.IS_24_HOUR;
    }

    function date() as Gregorian.Info {
        return Gregorian.utcInfo(new Time.Moment(Frame.MOMENT), Time.FORMAT_SHORT);
    }

    function seconds() as Number {
        return Frame.MOMENT;
    }

    // The simulator in a container is never in always-on. The skyline is worked out awake, so an
    // always-on frame is awake for its first 15 seconds.
    function scene(asleep as Boolean) as Number {
        return (Frame.ALWAYS_ON && System.getTimer() - _start > 15000) ? Scene.ALWAYS_ON : Scene.HIGH_POWER;
    }

    var _start as Number = System.getTimer();

    function heading() as Float or Null {
        return Frame.HEADING;
    }

    function place() as Place or Null {
        var place = Frame.PLACE;
        return place != null ? new Place(place[0], place[1], place[2], Frame.MOMENT - Frame.AGE) : null;
    }

}
