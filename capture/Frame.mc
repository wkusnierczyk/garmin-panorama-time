import Toybox.Lang;


// What one capture build shows. A tool that takes pictures writes its own copy of this file over a
// copy of the tree; this one is for building the capture by hand.
//
// The face keeps the last place it was given in storage, and shows it when there is none: a frame
// without a place needs a simulator that has shown none before.
module Frame {

    // Local time, seconds since 1970-01-01 00:00 as if UTC: Thursday 2026-11-12 10:09.
    const MOMENT = 1794478140;
    const ALWAYS_ON = false;
    const IS_24_HOUR = true;

    // 1e-5 degrees and metres: Zumikon. Null for no place.
    const PLACE = [4733100, 862400, 660] as Array<Number> or Null;
    // The place's age, seconds.
    const AGE = 600;
    // Degrees, or null for no compass.
    const HEADING = 150.0f as Float or Null;

}
