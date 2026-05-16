import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Sensor;
import Toybox.Timer;
import Toybox.WatchUi;

// Simple debug compass screen
class CompassDebugView extends WatchUi.View {

    private var _timer as Timer.Timer?;
    private var _compass as TiltCompass = new TiltCompass();
    var page as Number = 0;

    // Raw values for display
    private var _mx as Number = 0;
    private var _my as Number = 0;
    private var _mz as Number = 0;
    private var _ax as Number = 0;
    private var _ay as Number = 0;
    private var _az as Number = 0;
    private var _nativeH as Number = -1;

    function initialize() {
        View.initialize();
    }

    function onShow() as Void {
        Sensor.enableSensorEvents(method(:onSensor));
        _timer = new Timer.Timer();
        _timer.start(method(:onTick), 100, true);
    }

    function onSensor(info as Sensor.Info) as Void {
        _readInfo(info);
    }

    function onTick() as Void {
        _readInfo(Sensor.getInfo());
        WatchUi.requestUpdate();
    }

    function _readInfo(info as Sensor.Info) as Void {
        _compass.update(info);
        if ((info has :heading) && (info.heading != null)) {
            var h = Math.toDegrees(info.heading as Float).toFloat();
            if (h < 0.0f) { h += 360.0f; }
            _nativeH = h.toNumber();
        }
        if ((info has :mag) && (info.mag != null)) {
            var m = info.mag as Array<Number>;
            _mx = m[0]; _my = m[1];
            _mz = (m.size() > 2) ? m[2] : 0;
        }
        if ((info has :accel) && (info.accel != null)) {
            var a = info.accel as Array<Number>;
            _ax = a[0]; _ay = a[1];
            _az = (a.size() > 2) ? a[2] : 0;
        }
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(144, 8, Graphics.FONT_XTINY, (page+1).toString()+"/2", Graphics.TEXT_JUSTIFY_CENTER);

        if (page == 0) {
            dc.drawText(88, 4, Graphics.FONT_XTINY, "HEADING:", Graphics.TEXT_JUSTIFY_CENTER);
            dc.drawText(88, 20, Graphics.FONT_NUMBER_MILD, _compass.headingDeg.toNumber().toString(), Graphics.TEXT_JUSTIFY_CENTER);

            dc.drawText(88, 56, Graphics.FONT_XTINY, "NATIVE H:" + _nativeH.toString(), Graphics.TEXT_JUSTIFY_CENTER);

            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(88, 76, Graphics.FONT_XTINY, "M:" + _mx.toString() + "," + _my.toString() + "," + _mz.toString(), Graphics.TEXT_JUSTIFY_CENTER);

            dc.drawText(88, 94, Graphics.FONT_XTINY, "Range:" + _compass.headingRange.toNumber().toString(), Graphics.TEXT_JUSTIFY_CENTER);
            dc.drawText(88, 110, Graphics.FONT_XTINY, _compass.isCalibrated ? "CALIBRATED" : "NOT CAL", Graphics.TEXT_JUSTIFY_CENTER);
        } else {
            dc.drawText(88, 4, Graphics.FONT_XTINY, "ACCEL:", Graphics.TEXT_JUSTIFY_CENTER);
            dc.drawText(88, 22, Graphics.FONT_SMALL, "X:" + _ax.toString(), Graphics.TEXT_JUSTIFY_CENTER);
            dc.drawText(88, 42, Graphics.FONT_SMALL, "Y:" + _ay.toString(), Graphics.TEXT_JUSTIFY_CENTER);
            dc.drawText(88, 62, Graphics.FONT_SMALL, "Z:" + _az.toString(), Graphics.TEXT_JUSTIFY_CENTER);

            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(88, 86, Graphics.FONT_XTINY, "M:" + _mx.toString() + "," + _my.toString() + "," + _mz.toString(), Graphics.TEXT_JUSTIFY_CENTER);
            dc.drawText(88, 104, Graphics.FONT_XTINY, "SEL=page BACK=exit", Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    function onHide() as Void {
        Sensor.enableSensorEvents(null);
        if (_timer != null) {
            _timer.stop();
            _timer = null;
        }
    }
}
