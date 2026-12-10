using Toybox.Activity;
using Toybox.Position;
using Toybox.System;
using Toybox.Time;
using Toybox.Time.Gregorian;

import Toybox.Lang;


// The face's one read point for the watch: the clock, the display's state, where it is and which
// way it points. A capture build can answer in its place (graphics.jungle): its own Now.mc
// defines these same functions, and excludes the (:watch) ones.
module Now {

    (:watch)
    function clockTime() as System.ClockTime {
        return System.getClockTime();
    }

    (:watch)
    function is24Hour() as Boolean {
        return System.getDeviceSettings().is24Hour;
    }

    (:watch)
    function date() as Gregorian.Info {
        return Gregorian.info(Time.now(), Time.FORMAT_SHORT);
    }

    // Seconds since the epoch.
    (:watch)
    function seconds() as Number {
        return Time.now().value();
    }

    (:watch)
    function scene(asleep as Boolean) as Number {
        return Scene.choose((System has :getDisplayMode) ? System.getDisplayMode() : null, asleep);
    }

    // Degrees from true north that 12 o'clock points, or null. Activity's is the only compass a
    // watch face may read: Toybox.Sensor is closed to it.
    (:watch)
    function heading() as Float or Null {
        var info = Activity.getActivityInfo();
        var heading = info != null ? info.currentHeading : null;
        return heading != null ? Geo.norm((heading * Geo.DEGREES).toFloat()) : null;
    }

    // The watch's last known place, or null. A watch face cannot ask for a new one.
    (:watch)
    function place() as Place or Null {
        var info = Position.getInfo();
        var position = info.position;
        if (position == null) {
            return null;
        }
        var degrees = position.toDegrees();
        if (!Place.isReal(degrees[0], degrees[1])) {
            return null;
        }
        var activity = Activity.getActivityInfo();
        var height = activity != null ? activity.altitude : null;
        if (height == null) {
            height = info.altitude;
        }
        var when = info.when;
        return new Place((degrees[0] * 100000).toNumber(), (degrees[1] * 100000).toNumber(),
            height != null ? height.toNumber() : null, when != null ? when.value() : null);
    }

}
