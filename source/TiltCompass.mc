import Toybox.Lang;
import Toybox.Math;
import Toybox.Sensor;

// Simple compass using Garmin's built-in heading.
// Works correctly after figure-8 calibration.
class TiltCompass {

    var headingDeg as Float = 0.0f;
    var hasHeading as Boolean = false;

    // Calibration tracking
    var minHeading as Float = 999.0f;
    var maxHeading as Float = -999.0f;
    var headingRange as Float = 0.0f;
    var isCalibrated as Boolean = false;

    // Low-pass filter
    private const ALPHA = 0.3f;
    private var _filtered as Float = 0.0f;
    private var _hasFiltered as Boolean = false;

    // Track heading samples for range calculation
    private var _samples as Array<Float> = new Array<Float>[36]; // 10° buckets
    private var _bucketCount as Number = 0;

    function initialize() {
        for (var i = 0; i < 36; i++) {
            _samples[i] = 0.0f;
        }
    }

    function update(info as Sensor.Info) as Void {
        if ((info has :heading) && (info.heading != null)) {
            var deg = Math.toDegrees(info.heading as Float).toFloat();
            if (deg < 0.0f) { deg += 360.0f; }
            if (deg >= 360.0f) { deg -= 360.0f; }

            // Low-pass filter
            if (_hasFiltered) {
                var diff = deg - _filtered;
                if (diff > 180.0f) { diff -= 360.0f; }
                if (diff < -180.0f) { diff += 360.0f; }
                _filtered = _filtered + ALPHA * diff;
                if (_filtered < 0.0f) { _filtered += 360.0f; }
                if (_filtered >= 360.0f) { _filtered -= 360.0f; }
            } else {
                _filtered = deg;
                _hasFiltered = true;
            }

            headingDeg = _filtered;
            hasHeading = true;

            // Track calibration: count how many 10° buckets we've seen
            var bucket = (deg / 10.0f).toNumber();
            if (bucket >= 0 && bucket < 36) {
                if (_samples[bucket] == 0.0f) {
                    _samples[bucket] = 1.0f;
                    _bucketCount++;
                }
            }

            // Consider calibrated when we've seen at least 30 of 36 buckets (300° coverage)
            if (_bucketCount >= 30) {
                isCalibrated = true;
            }
            headingRange = _bucketCount * 10.0f;
        }
    }

    function resetCalibration() as Void {
        _bucketCount = 0;
        isCalibrated = false;
        for (var i = 0; i < 36; i++) {
            _samples[i] = 0.0f;
        }
    }
}
