import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Sensor;
import Toybox.Timer;
import Toybox.WatchUi;

// Calibration screen shown before the first game of a session.
// User moves their arm in a figure-8 pattern until compass covers 300°+.
// Pops itself when done — the main view below renders the countdown.
class CalibrateView extends WatchUi.View {

    private var _timer as Timer.Timer?;
    private var _compass as TiltCompass;
    private var _engine as GameEngine;
    private var _dotAngle as Number = 0;
    private var _readyTicks as Number = 0;

    const CX = 88;
    const CY = 78;

    function initialize(engine as GameEngine, compass as TiltCompass) {
        View.initialize();
        _engine = engine;
        _compass = compass;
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
        _dotAngle = (_dotAngle + 6) % 360;

        if (_compass.isCalibrated) {
            if (_readyTicks == 0) {
                _readyTicks = 15; // show READY! ~0.75s before starting
            } else {
                _readyTicks--;
                if (_readyTicks <= 0) {
                    _done();
                    return;
                }
            }
        }

        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        Ui.bubbleRing(dc);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(144, 30, Graphics.FONT_XTINY, "CAL", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        if (_compass.isCalibrated) {
            Ui.banner(dc, "CALIBRATE");
            Ui.pill(dc, 38, 64, 100, 28, "READY!", Graphics.FONT_SMALL, true);
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(CX, 104, Graphics.FONT_XTINY, "STARTING...", Graphics.TEXT_JUSTIFY_CENTER);
        } else {
            Ui.banner(dc, "CALIBRATE");

            _drawFigure8(dc);

            // Progress bar with rounded ends
            var pct = _compass.headingRange / 360.0f;
            if (pct > 1.0f) { pct = 1.0f; }
            var barX = 24;
            var barW = 100;
            var barY = 110;

            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(barX, barY, barW, 10, 5);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(barX + 1, barY + 1, barW - 2, 8, 4);

            var fillW = ((barW - 2) * pct).toNumber();
            if (fillW > 2) {
                dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
                if (fillW > 8) {
                    dc.fillRoundedRectangle(barX + 1, barY + 1, fillW, 8, 4);
                } else {
                    dc.fillRectangle(barX + 1, barY + 1, fillW, 8);
                }
            }

            var pctNum = (pct * 100).toNumber();
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(132, 115, Graphics.FONT_XTINY, pctNum.toString() + "%", Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(CX, 126, Graphics.FONT_XTINY, "MOVE YOUR ARM", Graphics.TEXT_JUSTIFY_CENTER);
            dc.drawText(CX, 140, Graphics.FONT_XTINY, "IN A FIGURE 8", Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    // Animated guide: a small watch glyph travels a true figure-8
    // curve marked with direction arrows, showing the arm movement.
    function _drawFigure8(dc as Dc) as Void {
        // The 8-path as a polyline along the Lissajous curve
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        var prev = _pathPoint(0);
        for (var i = 1; i <= 36; i++) {
            var p = _pathPoint(i * 10);
            dc.drawLine(prev[0], prev[1], p[0], p[1]);
            prev = p;
        }

        // Direction arrows at the top and bottom of the eight
        _drawPathArrow(dc, 90);
        _drawPathArrow(dc, 270);

        // Watch glyph position along the path
        var pos = _pathPoint(_dotAngle);
        _drawWatchGlyph(dc, pos[0], pos[1]);
    }

    // Point on the figure-8 for a phase angle 0-359.
    // Vertical eight (2:1 Lissajous) — crosses itself at the center,
    // so it reads as a real "8", not two circles.
    private function _pathPoint(a as Number) as Array<Number> {
        var t = Math.toRadians(a);
        var x = CX + (26.0 * Math.sin(2.0 * t)).toNumber();
        var y = CY - (20.0 * Math.sin(t)).toNumber();
        return [x, y] as Array<Number>;
    }

    // Arrowhead on the path at phase angle a, oriented along travel
    private function _drawPathArrow(dc as Dc, a as Number) as Void {
        var p1 = _pathPoint(a);
        var p2 = _pathPoint(a + 12);
        var dx = p2[0] - p1[0];
        var dy = p2[1] - p1[1];
        if (dx.abs() >= dy.abs()) {
            _drawArrowHead(dc, p2[0], p2[1], (dx >= 0) ? 1 : -1, 0);
        } else {
            _drawArrowHead(dc, p2[0], p2[1], 0, (dy >= 0) ? 1 : -1);
        }
    }

    // Small ">" style arrow head pointing along (dx, dy)
    private function _drawArrowHead(dc as Dc, x as Number, y as Number, dx as Number, dy as Number) as Void {
        if (dx != 0) {
            dc.drawLine(x, y, x - 4 * dx, y - 3);
            dc.drawLine(x, y, x - 4 * dx, y + 3);
        } else {
            dc.drawLine(x, y, x - 3, y - 4 * dy);
            dc.drawLine(x, y, x + 3, y - 4 * dy);
        }
    }

    // Tiny watch: rounded body with a crown notch, tilted by path segment
    private function _drawWatchGlyph(dc as Dc, x as Number, y as Number) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);

        // Body (7x9 rounded rect reads as a watch face at this size)
        dc.fillRoundedRectangle(x - 4, y - 5, 8, 10, 2);

        // Straps: short stubs above/below, tilt hint by quadrant
        var seg = (_dotAngle / 90) % 4; // 0..3
        dc.setPenWidth(2);
        if (seg == 0 || seg == 2) {
            dc.drawLine(x, y - 5, x, y - 8);
            dc.drawLine(x, y + 5, x, y + 8);
        } else {
            dc.drawLine(x - 1, y - 5, x - 2, y - 8);
            dc.drawLine(x + 1, y + 5, x + 2, y + 8);
        }
        dc.setPenWidth(1);

        // Crown notch
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, 1);
    }

    private function _done() as Void {
        // Set state before popping so the main view's next frame
        // already shows the countdown (no stale menu frame).
        _engine.beginCountdown();
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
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

    function onSelect() as Boolean {
        if (_compass.isCalibrated) {
            _engine.beginCountdown();
            WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        }
        return true;
    }

    function onBack() as Boolean {
        _engine.state = GameState.MENU;
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

    // Hidden skip (long-press UP) — the simulator can never reach 300°
    // of real heading coverage, so gameplay would be unreachable there.
    function onMenu() as Boolean {
        _engine.beginCountdown();
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        return true;
    }
}
