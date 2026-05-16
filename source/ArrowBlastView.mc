import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Sensor;
import Toybox.Timer;
import Toybox.WatchUi;

class ArrowBlastView extends WatchUi.View {

    private var _engine as GameEngine;
    private var _timer as Timer.Timer?;
    private var _compass as TiltCompass = new TiltCompass();

    // Instinct 2 semi-octagon display
    const CX = 88;
    const CY = 100;
    const ARENA_R = 62;

    // Bubble (top-right subscreen)
    const BUBBLE_X = 144;
    const BUBBLE_Y = 20;

    function initialize(engine as GameEngine) {
        View.initialize();
        _engine = engine;
    }

    function onShow() as Void {
        Sensor.enableSensorEvents(method(:onSensor));
        _timer = new Timer.Timer();
        _timer.start(method(:onTick), 25, true);
    }

    function onSensor(info as Sensor.Info) as Void {
        _compass.update(info);
        if (_compass.hasHeading) {
            _engine.setHeadingDeg(_compass.headingDeg);
        }
    }

    private var _renderCount as Number = 0;
    private var _animFrame as Number = 0;

    function onTick() as Void {
        var info = Sensor.getInfo();
        _compass.update(info);
        if (_compass.hasHeading) {
            _engine.setHeadingDeg(_compass.headingDeg);
        }

        // Game logic every 4th frame (~100ms)
        _renderCount++;
        if (_renderCount >= 4) {
            _renderCount = 0;
            _engine.tick();
        }

        _animFrame++;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        if (_engine.state == _engine.STATE_MENU) {
            drawMenu(dc);
        } else if (_engine.state == _engine.STATE_PLAYING) {
            drawGame(dc);
        } else {
            drawGameOver(dc);
        }
    }

    function drawMenu(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(BUBBLE_X, 8, Graphics.FONT_XTINY, "PLAY", Graphics.TEXT_JUSTIFY_CENTER);

        // Title shifted left to fit semi-octagon, with slide-in effect
        var titleX = 78;
        // Subtle bounce: title Y oscillates ±2px
        var bounce = (_animFrame % 40 < 20) ? 0 : 1;

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(titleX, 34 + bounce, Graphics.FONT_LARGE, "ARROW", Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(titleX, 61 - bounce, Graphics.FONT_LARGE, "BLAST", Graphics.TEXT_JUSTIFY_CENTER);

        // Decorative line under title
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(titleX - 40, 90, titleX + 40, 90);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(titleX, 94, Graphics.FONT_XTINY, "Turn your body to aim", Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(titleX, 110, Graphics.FONT_XTINY, "SELECT to shoot", Graphics.TEXT_JUSTIFY_CENTER);

        // Pulsing START button — blinks between white and gray
        var pulse = (_animFrame % 30 < 20);
        dc.setColor(pulse ? Graphics.COLOR_WHITE : Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(titleX, 130, Graphics.FONT_SMALL, "> START <", Graphics.TEXT_JUSTIFY_CENTER);
    }

    function drawGameOver(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(BUBBLE_X, 8, Graphics.FONT_XTINY, "END", Graphics.TEXT_JUSTIFY_CENTER);

        dc.drawText(CX, 40, Graphics.FONT_LARGE, "GAME", Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(CX, 65, Graphics.FONT_LARGE, "OVER", Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(CX, 95, Graphics.FONT_SMALL, "Score:" + _engine.score.toString(), Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(CX, 118, Graphics.FONT_SMALL, "Level:" + _engine.level.toString(), Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(CX, 148, Graphics.FONT_XTINY, "SELECT=retry", Graphics.TEXT_JUSTIFY_CENTER);
    }

    function drawGame(dc as Dc) as Void {
        // === BUBBLE: Score ===
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(BUBBLE_X, 4, Graphics.FONT_XTINY, "PTS", Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(BUBBLE_X, 20, Graphics.FONT_NUMBER_MILD, _engine.score.toString(), Graphics.TEXT_JUSTIFY_CENTER);

        // === ARENA ===

        // Boundary circle
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(CX, CY, ARENA_R);

        // Draw targets — rotated by compass heading
        for (var i = 0; i < 6; i++) {
            var t = _engine.targets[i];
            if (t != null && t.alive) {
                drawTarget(dc, t);
            }
        }

        // Shot flash line (always shoots up from center)
        if (_engine.shotTicks > 0) {
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(CX, CY, CX, CY - ARENA_R);
        }

        // FIXED ARROW — always pointing UP (like compass needle)
        drawArrow(dc);

        // Center dot
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(CX, CY, 2);

        // Lives — bottom
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var livesY = CY + ARENA_R + 6;
        for (var l = 0; l < _engine.lives; l++) {
            dc.fillCircle(CX - 14 + (l * 14), livesY, 3);
        }

        // Level
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(20, CY - 6, Graphics.FONT_XTINY, "L" + _engine.level.toString(), Graphics.TEXT_JUSTIFY_LEFT);

        // Hit flash
        if (_engine.hitFlash > 0) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawCircle(CX, CY, 10);
            dc.drawCircle(CX, CY, 12);
        }
    }

    function drawArrow(dc as Dc) as Void {
        // Fixed arrow pointing UP — same as Garmin compass needle
        // Small slim filled triangle, tip at top

        var tipY = CY - 15;
        var baseY = CY + 2;
        var spread = 4;

        // Fill triangle with lines from base to tip
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        var steps = 8;
        for (var s = 0; s <= steps; s++) {
            var bx = (CX - spread) + ((spread * 2 * s) / steps);
            dc.drawLine(CX, tipY, bx, baseY);
        }
        dc.setPenWidth(1);

        // Thin tail line down
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(CX, CY, CX, CY + 8);
    }

    function drawTarget(dc as Dc, t as Target) as Void {
        // Get screen angle: target rotates based on compass heading
        var screenAngle = _engine.getScreenAngle(t.angle);
        var halfSpan = t.arcSpan / 2;

        // Convert to Garmin drawArc coords (0=east/right, CCW)
        var startG = 90 - (screenAngle.toNumber() + halfSpan);
        var endG = 90 - (screenAngle.toNumber() - halfSpan);

        while (startG < 0) { startG += 360; }
        while (endG < 0) { endG += 360; }
        startG = startG % 360;
        endG = endG % 360;

        // Scale radius to arena
        var r = (t.radius * ARENA_R) / 82;

        // Main arc
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawArc(CX, CY, r, Graphics.ARC_COUNTER_CLOCKWISE, startG, endG);

        // Shadow arc
        if (r > 15) {
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(1);
            dc.drawArc(CX, CY, r - 3, Graphics.ARC_COUNTER_CLOCKWISE, startG, endG);
        }
        dc.setPenWidth(1);
    }

    function onHide() as Void {
        Sensor.enableSensorEvents(null);
        if (_timer != null) {
            _timer.stop();
            _timer = null;
        }
    }
}
