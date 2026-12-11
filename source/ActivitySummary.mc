import Toybox.Lang;

//! A snapshot of the stats taken at the moment the activity is saved.
//!
//! The summary screen **must not** read Activity.Info: after session.save() the session
//! ceases to exist and the firmware returns zeros and nulls. Without the snapshot the values
//! show up for a fraction of a second and then vanish.
class ActivitySummary {

    var elapsedTime as Number?;
    var movingTime as Number?;
    var distance as Float?;
    var totalAscent as Number?;
    var totalDescent as Number?;
    var maxSpeed as Float?;
    var averageSpeed as Float?;
    var calories as Number?;
    var averageHeartRate as Number?;
    var maxHeartRate as Number?;

    var ascentCount as Number = 0;
    var descentCount as Number = 0;
    var ascentTime as Number = 0;
    var descentTime as Number = 0;
    var ascentDistance as Float = 0.0;
    var descentDistance as Float = 0.0;
    var ascentGain as Number = 0;
    var descentLoss as Number = 0;
    var maxDescentSpeed as Float = 0.0;
    var laps as Number = 0;

    function initialize() {
    }

    //! Average ascent speed, in m/s. Computed from aggregates, because the firmware doesn't
    //! know about our split into ascents and descents.
    function getAscentAverageSpeed() as Float? {
        return averageOf(ascentDistance, ascentTime);
    }

    function getDescentAverageSpeed() as Float? {
        return averageOf(descentDistance, descentTime);
    }

    private function averageOf(distance as Float, time as Number) as Float? {
        if (time <= 0) {
            return null;
        }
        return distance / (time / 1000.0);
    }
}
