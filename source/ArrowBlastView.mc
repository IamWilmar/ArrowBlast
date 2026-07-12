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
    private var _compass as TiltCompass;

    // Instinct 2 semi-octagon display
    const CX = 88;
    const CY = 100;
    const ARENA_R = 62;

    // Bubble (top-right subscreen) center
    const BUBBLE_X = 144;

    function initialize(engine as GameEngine, compass as TiltCompass) {
        View.initialize();
        _engine = engine;
        _compass = compass;
    }

    function onShow() as Void {
        Sensor.enableSensorEvents(method(:onSensor));
        _timer = new Timer.Timer();
        // 50ms is the real hardware minimum — asking for less gets
        // silently clamped and slows the whole game down
        _timer.start(method(:onTick), 50, true);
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

        // Game logic every 2nd frame (~100ms)
        _renderCount++;
        if (_renderCount >= 2) {
            _renderCount = 0;
            _engine.tick();
        }

        _animFrame++;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        if (_engine.state == GameState.MENU) {
            drawMenu(dc);
        } else if (_engine.state == GameState.DIFFICULTY) {
            drawDifficulty(dc);
        } else if (_engine.state == GameState.COUNTDOWN) {
            drawCountdown(dc);
        } else if (_engine.state == GameState.PLAYING) {
            drawGame(dc);
        } else if (_engine.state == GameState.PAUSED) {
            drawGame(dc);
            drawPaused(dc);
        } else {
            drawGameOver(dc);
        }
    }

    // === MENU ===

    function drawMenu(dc as Dc) as Void {
        // Bubble: framed play glyph
        Ui.bubbleRing(dc);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        for (var k = 0; k <= 12; k++) {
            var half = ((12 - k) * 8) / 12;
            dc.drawLine(140 + k, 30 - half, 140 + k, 30 + half);
        }

        // Title with subtle bounce
        var bounce = (_animFrame % 20 < 10) ? 0 : 1;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(56, 26 + bounce, Graphics.FONT_LARGE, "ARROW", Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(56, 52 - bounce, Graphics.FONT_LARGE, "BLAST", Graphics.TEXT_JUSTIFY_CENTER);

        // Arrow logo under the title
        dc.setPenWidth(2);
        dc.drawLine(20, 88, 112, 88);
        dc.drawLine(112, 88, 102, 82);
        dc.drawLine(112, 88, 102, 94);
        dc.drawLine(28, 88, 22, 80);
        dc.drawLine(34, 88, 28, 80);
        dc.drawLine(28, 88, 22, 96);
        dc.drawLine(34, 88, 28, 96);
        dc.setPenWidth(1);

        // Best score plaque
        Ui.plaque(dc, 52, 98, 72, 18, "BEST " + _engine.bestOverall().toString(), Graphics.FONT_XTINY);

        // START pill with blinking chevrons
        Ui.pill(dc, 46, 122, 84, 20, "START", Graphics.FONT_XTINY, true);
        if (_animFrame % 16 < 10) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(36, 132, Graphics.FONT_XTINY, ">", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(140, 132, Graphics.FONT_XTINY, "<", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(CX, 146, Graphics.FONT_XTINY, "DOWN = HELP", Graphics.TEXT_JUSTIFY_CENTER);
    }

    // === DIFFICULTY ===

    function drawDifficulty(dc as Dc) as Void {
        Ui.banner(dc, "DIFFICULTY");
        Ui.bubbleRing(dc);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(BUBBLE_X, 30, Graphics.FONT_XTINY, "MODE", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        for (var i = 0; i < 3; i++) {
            var y = 38 + (i * 29);
            var selected = (i == _engine.diffSel);

            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(10, y, 110, 24, 12);
            if (!selected) {
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
                dc.fillRoundedRectangle(11, y + 1, 108, 22, 11);
            }

            // Name left, best score right, inside the pill
            dc.setColor(selected ? Graphics.COLOR_BLACK : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(24, y + 12, Graphics.FONT_XTINY, Difficulty.NAMES[i], Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(108, y + 12, Graphics.FONT_XTINY, _engine.bestScores[i].toString(), Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
        }

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(CX, 132, Graphics.FONT_XTINY, "UP/DN PICK   SELECT GO", Graphics.TEXT_JUSTIFY_CENTER);
    }

    // === COUNTDOWN ===

    function drawCountdown(dc as Dc) as Void {
        Ui.banner(dc, "GET READY");

        // Sweeping ring drains as the countdown runs
        var deg = _engine.countdownTicks * 12;
        if (deg > 360) { deg = 360; }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(5);
        if (deg >= 360) {
            dc.drawCircle(CX, CY, 52);
        } else if (deg > 0) {
            dc.drawArc(CX, CY, 52, Graphics.ARC_COUNTER_CLOCKWISE, 90, (90 + deg) % 360);
        }
        dc.setPenWidth(1);

        var digit = ((_engine.countdownTicks - 1) / 10) + 1;
        dc.drawText(CX, CY, Graphics.FONT_NUMBER_HOT, digit.toString(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // === PAUSE ===

    function drawPaused(dc as Dc) as Void {
        // Dither-dim the frozen game
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, 0, 176, 176);

        // Panel with outline
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(28, 34, 120, 100, 6);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(30, 36, 116, 96, 5);

        // Inverted header strip inside the panel
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(34, 42, 108, 20, 4);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(CX, 51, Graphics.FONT_XTINY, "PAUSED",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        Ui.pill(dc, 44, 70, 88, 22, "RESUME", Graphics.FONT_XTINY, _engine.pauseSel == 0);
        Ui.pill(dc, 44, 100, 88, 22, "QUIT", Graphics.FONT_XTINY, _engine.pauseSel == 1);
    }

    // === GAME OVER ===

    function drawGameOver(dc as Dc) as Void {
        Ui.banner(dc, "GAME OVER");
        Ui.bubbleRing(dc);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(BUBBLE_X, 30, Graphics.FONT_XTINY, "END", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.drawText(CX, 58, Graphics.FONT_NUMBER_HOT, _engine.score.toString(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        if (_engine.newBest) {
            if (_animFrame % 12 < 8) {
                Ui.pill(dc, 38, 84, 100, 18, "NEW BEST!", Graphics.FONT_XTINY, true);
            }
        } else {
            Ui.plaque(dc, 52, 84, 72, 18, "BEST " + _engine.bestScores[_engine.difficulty].toString(), Graphics.FONT_XTINY);
        }

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(CX, 108, Graphics.FONT_XTINY,
            "LVL " + _engine.level.toString() + "   ACC " + _engine.accuracyPct().toString() + "%",
            Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(CX, 122, Graphics.FONT_XTINY,
            "STREAK " + _engine.bestStreak.toString() + "   " + _engine.hits.toString() + "/" + _engine.shotsFired.toString(),
            Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(CX, 140, Graphics.FONT_XTINY, "SELECT RETRY  BACK MENU", Graphics.TEXT_JUSTIFY_CENTER);
    }

    // === GAMEPLAY ===

    function drawGame(dc as Dc) as Void {
        // Bubble: framed score — number centered in the ring, label below
        Ui.bubbleRing(dc);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(BUBBLE_X, 24, Graphics.FONT_NUMBER_MILD, _engine.score.toString(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(BUBBLE_X, 40, Graphics.FONT_XTINY, "PTS", Graphics.TEXT_JUSTIFY_CENTER);

        // Boundary circle
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(CX, CY, ARENA_R);

        // Targets — rotated by compass heading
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

        // Miss feedback — short broken line + MISS
        if (_engine.missTicks > 0) {
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(CX, CY - 20, CX, CY - 28);
            dc.drawLine(CX, CY - 36, CX, CY - 44);
            dc.drawText(CX + 12, CY - 44, Graphics.FONT_XTINY, "MISS", Graphics.TEXT_JUSTIFY_LEFT);
        }

        // FIXED ARROW — always pointing UP (like compass needle)
        drawArrow(dc);

        // Center dot
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(CX, CY, 2);

        // Lives — hearts along the bottom; hollow = lost
        var startX = CX - ((_engine.maxLives - 1) * 16) / 2;
        for (var l = 0; l < _engine.maxLives; l++) {
            Ui.heart(dc, startX + (l * 16), 164, l < _engine.lives);
        }

        // Level chip — left edge
        Ui.plaque(dc, 2, 90, 30, 20, "L" + _engine.level.toString(), Graphics.FONT_XTINY);

        // Streak multiplier chip — right edge
        if (_engine.multiplier > 1) {
            Ui.pill(dc, 146, 90, 28, 20, "x" + _engine.multiplier.toString(), Graphics.FONT_XTINY, true);
        }

        // Level-up announcement — blinking above the arena
        if (_engine.levelFlash > 0 && (_animFrame % 4 < 2)) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(CX, CY - ARENA_R - 14, Graphics.FONT_XTINY, "LVL " + _engine.level.toString(), Graphics.TEXT_JUSTIFY_CENTER);
        }

        // GO! overlay right after countdown
        if (_engine.goTicks > 0) {
            Ui.pill(dc, 58, 40, 60, 24, "GO!", Graphics.FONT_SMALL, true);
        }

        // Hit flash
        if (_engine.hitFlash > 0) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawCircle(CX, CY, 10);
            dc.drawCircle(CX, CY, 12);
        }
    }

    function drawArrow(dc as Dc) as Void {
        // Fixed arrow pointing UP — same as Garmin compass needle
        var tipY = CY - 15;
        var baseY = CY + 2;
        var spread = 4;

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        var steps = 8;
        for (var s = 0; s <= steps; s++) {
            var bx = (CX - spread) + ((spread * 2 * s) / steps);
            dc.drawLine(CX, tipY, bx, baseY);
        }
        dc.setPenWidth(1);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(CX, CY, CX, CY + 8);
    }

    function drawTarget(dc as Dc, t as Target) as Void {
        // Danger blink when closing in on the center
        if (t.radius < 25 && (_animFrame % 6 >= 3)) {
            return;
        }

        var screenAngle = _engine.getScreenAngle(t.angle);
        var halfSpan = t.arcSpan / 2;

        var startG = 90 - (screenAngle.toNumber() + halfSpan);
        var endG = 90 - (screenAngle.toNumber() - halfSpan);

        while (startG < 0) { startG += 360; }
        while (endG < 0) { endG += 360; }
        startG = startG % 360;
        endG = endG % 360;

        var r = (t.radius * ARENA_R) / 82;

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawArc(CX, CY, r, Graphics.ARC_COUNTER_CLOCKWISE, startG, endG);

        if (t.isBonus) {
            // Bonus target: second outer arc, blinking on its own phase
            if (_animFrame % 8 < 5) {
                dc.setPenWidth(1);
                dc.drawArc(CX, CY, r + 4, Graphics.ARC_COUNTER_CLOCKWISE, startG, endG);
            }
        } else if (r > 15) {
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
