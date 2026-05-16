import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Sensor;
import Toybox.Timer;
import Toybox.WatchUi;

// Calibration screen shown before the game starts.
// User rotates wrist in figure-8 pattern until compass covers 300°+.
class CalibrateView extends WatchUi.View {

    private var _timer as Timer.Timer?;
    private var _compass as TiltCompass;
    private var _engine as GameEngine;
    private var _dotAngle as Number = 0;

    const CX = 88;
    const CY = 80;

    function initialize(engine as GameEngine, compass as TiltCompass) {
        View.initialize();
        _engine = engine;
        _compass = compass;
        _compass.resetCalibration();
    }

    function onShow() as Void {
        Sensor.enableSensorEvents(method(:onSensor));
        _timer = new Timer.Timer();
        _timer.start(method(:onTick), 50, true); // 20fps
    }

    function onSensor(info as Sensor.Info) as Void {
        _compass.update(info);
    }

    function onTick() as Void {
        _compass.update(Sensor.getInfo());
        _dotAngle = (_dotAngle + 8) % 360;

        // Auto-advance when calibrated
        if (_compass.isCalibrated) {
            _startGame();
            return;
        }

        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);

        if (_compass.isCalibrated) {
            // Ready!
            dc.drawText(CX, 40, Graphics.FONT_LARGE, "READY!", Graphics.TEXT_JUSTIFY_CENTER);
            dc.drawText(CX, 80, Graphics.FONT_XTINY, "Starting...", Graphics.TEXT_JUSTIFY_CENTER);
        } else {
            // Calibrating
            dc.drawText(CX, 8, Graphics.FONT_SMALL, "CALIBRATE", Graphics.TEXT_JUSTIFY_CENTER);

            // Draw figure-8 animation
            _drawFigure8(dc);

            // Progress bar
            var pct = _compass.headingRange / 360.0f;
            if (pct > 1.0f) { pct = 1.0f; }
            var barW = 120;
            var barX = CX - barW / 2;
            var barY = 108;

            dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawRectangle(barX, barY, barW, 8);

            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            var fillW = (barW * pct).toNumber();
            if (fillW > 0) {
                dc.fillRectangle(barX + 1, barY + 1, fillW - 1, 6);
            }

            // Percentage text
            var pctNum = (pct * 100).toNumber();
            dc.drawText(CX, 118, Graphics.FONT_XTINY, pctNum.toString() + "%", Graphics.TEXT_JUSTIFY_CENTER);

            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(CX, 132, Graphics.FONT_XTINY, "Rotate wrist in 8", Graphics.TEXT_JUSTIFY_CENTER);
        }

        // Bubble
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(144, 8, Graphics.FONT_XTINY, "CAL", Graphics.TEXT_JUSTIFY_CENTER);
    }

    // Animated figure-8 to show the user what to do
    function _drawFigure8(dc as Dc) as Void {
        var r = 18;
        var cy1 = CY - 10;
        var cy2 = CY + 14;

        // Draw the 8 shape
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(CX, cy1, r);
        dc.drawCircle(CX, cy2, r);

        // Animated dot traveling the figure-8
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var t = Math.toRadians(_dotAngle);
        var dx = 0;
        var dy = 0;
        if (_dotAngle < 180) {
            // Top circle
            dx = CX + (r * Math.sin(t * 2)).toNumber();
            dy = cy1 - (r * Math.cos(t * 2)).toNumber();
        } else {
            // Bottom circle
            var t2 = t - Math.PI;
            dx = CX - (r * Math.sin(t2 * 2)).toNumber();
            dy = cy2 + (r * Math.cos(t2 * 2)).toNumber();
        }
        dc.fillCircle(dx, dy, 4);
    }

    private function _startGame() as Void {
        _engine.start();
        // Replace this view with the game view
        var gameView = new ArrowBlastView(_engine);
        var gameDelegate = new ArrowBlastDelegate(_engine);
        WatchUi.switchToView(gameView, gameDelegate, WatchUi.SLIDE_LEFT);
    }

    function onHide() as Void {
        Sensor.enableSensorEvents(null);
        if (_timer != null) {
            _timer.stop();
            _timer = null;
        }
    }
}

class CalibrateDelegate extends WatchUi.BehaviorDelegate {
    private var _engine as GameEngine;
    private var _compass as TiltCompass;

    function initialize(engine as GameEngine, compass as TiltCompass) {
        BehaviorDelegate.initialize();
        _engine = engine;
        _compass = compass;
    }

    // Allow skipping calibration
    function onSelect() as Boolean {
        if (_compass.isCalibrated) {
            _engine.start();
            var gameView = new ArrowBlastView(_engine);
            var gameDelegate = new ArrowBlastDelegate(_engine);
            WatchUi.switchToView(gameView, gameDelegate, WatchUi.SLIDE_LEFT);
            return true;
        }
        return true;
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}
