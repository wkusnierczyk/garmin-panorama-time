import Toybox.Lang;


// The time and the date as they are written (design/DESIGN.md section 4).
module Clock {

    const DAYS = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"] as Array<String>;
    const MONTHS = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"] as Array<String>;

    // Two digits either way, so that nothing moves from one hour to the next.
    function hour(hour as Number, is24Hour as Boolean) as String {
        if (!is24Hour) {
            hour = (hour + 11) % 12 + 1;
        }
        return hour.format("%02d");
    }

    // "THU 12 NOV". weekday and month count from 1.
    function date(weekday as Number, day as Number, month as Number) as String {
        return DAYS[weekday - 1] + " " + day + " " + MONTHS[month - 1];
    }

}
