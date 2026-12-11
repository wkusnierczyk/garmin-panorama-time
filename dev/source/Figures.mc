using Toybox.Activity;
using Toybox.Application.Storage;
using Toybox.Position;
using Toybox.System;
using Toybox.Time;

import Toybox.Lang;


// What the development build measures for wkusnierczyk/garmin-panorama-time#8: whether a watch face
// gets a heading, awake and in always-on, how fast it follows, how old the position is, and what
// the face's work takes. Counts run from the build's start.
class Figures {

    // Updates, those without a heading, and those whose heading differs from the one before by a
    // degree or more: awake, then in always-on.
    var updates as Array<Number> = [0, 0] as Array<Number>;
    var blank as Array<Number> = [0, 0] as Array<Number>;
    var turned as Array<Number> = [0, 0] as Array<Number>;
    private var _last as Array<Float or Null> = [null, null] as Array<Float or Null>;
    // Since the wrist came up: when, the first heading, and how long until it first moved.
    private var _wokeAt as Number = 0;
    var first as Float or Null = null;
    var movedAfter as Number or Null = null;
    private var _awake as Boolean = false;

    // Milliseconds: the shortest time between two updates awake, the last update and the longest.
    var between as Number = 100000;
    var took as Number = 0;
    var longest as Number = 0;
    private var _before as Number = 0;
    // The skylines: updates and milliseconds the last one took.
    var slices as Number = 0;
    var sliced as Number = 0;
    private var _startedAt as Number or Null = null;
    private var _slices as Number = 0;

    // An update that started at a time, with the heading the watch gave, and whether a skyline was
    // being worked out in it.
    function update(start as Number, end as Number, scene as Number, heading as Float or Null, working as Boolean) as Void {
        if (scene == Scene.OFF) {
            return;
        }
        var awake = scene == Scene.HIGH_POWER;
        var i = awake ? 0 : 1;
        if (awake && !_awake) {
            _wokeAt = start;
            first = heading;
            movedAfter = null;
            log("wake " + text(heading));
        } else if (!awake && _awake) {
            log("sleep " + text(heading));
        }
        updates[i] += 1;
        var last = _last[i];
        if (heading == null) {
            blank[i] += 1;
        } else if (last != null && Geo.turn(heading, last).abs() >= 1) {
            turned[i] += 1;
        }
        _last[i] = heading;
        var from = first;
        if (awake && movedAfter == null && heading != null && (from == null || Geo.turn(heading, from).abs() >= 2)) {
            movedAfter = start - _wokeAt;
            log("moved " + text(heading) + " after " + movedAfter);
        }
        if (awake && _awake && start - _before < between) {
            between = start - _before;
        }
        _before = start;
        _awake = awake;
        took = end - start;
        longest = took > longest ? took : longest;

        if (working) {
            if (_startedAt == null) {
                _startedAt = start;
                _slices = 0;
            }
            _slices += 1;
        } else if (_startedAt != null) {
            slices = _slices;
            sliced = start - (_startedAt as Number);
            _startedAt = null;
            log("skyline " + slices + " updates " + sliced + " ms");
        }
    }

    // The longest in the middle, where the screen is widest.
    function lines() as Array<String> {
        var info = Position.getInfo();
        var position = info.position;
        var when = info.when;
        var degrees = position != null ? position.toDegrees() : [0.0d, 0.0d] as [Double, Double];
        var activity = Activity.getActivityInfo();
        var stats = System.getSystemStats();
        return [
            "age " + (when != null ? (Time.now().value() - when.value()) / 60 + " min" : "?"),
            "fix " + (position == null ? "none" : degrees[0].format("%.3f") + " " + degrees[1].format("%.3f")) + " q" + info.accuracy,
            "height fix " + whole(info.altitude) + ", now " + whole(activity != null ? activity.altitude : null),
            "awake " + counts(0),
            "always-on " + counts(1),
            "woke " + text(first) + ", moved " + (movedAfter != null ? movedAfter + " ms" : "no"),
            "apart " + between + " ms, sky " + slices + "/" + sliced,
            "update " + took + ", max " + longest + " ms",
            "memory " + stats.usedMemory / 1024 + "/" + stats.totalMemory / 1024 + " KB"
        ] as Array<String>;
    }

    private function counts(i as Number) as String {
        return updates[i] + "/" + blank[i] + "/" + turned[i];
    }

    private function text(heading as Float or Null) as String {
        return heading != null ? heading.format("%.0f") : "none";
    }

    private function whole(height as Float or Null) as String {
        return height != null ? height.format("%.0f") : "?";
    }

    private function log(event as String) as Void {
        var clock = System.getClockTime();
        System.println(clock.hour.format("%02d") + ":" + clock.min.format("%02d") + ":" + clock.sec.format("%02d") + " " + event);
    }

}
