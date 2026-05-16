import Toybox.Attention;
import Toybox.Lang;
import Toybox.Math;

class Target {
    var angle as Float;      // base angle in world space (0-359)
    var radius as Number;    // distance from center (shrinks over time), 82=edge
    var arcSpan as Number;   // how wide the arc is in degrees
    var speed as Number = 1; // how fast it moves inward (increases with level)
    var alive as Boolean = true;

    function initialize(a as Float, span as Number) {
        angle = a;
        arcSpan = span;
        radius = 82;
        alive = true;
    }
}

class GameEngine {

    var STATE_MENU as Number = 0;
    var STATE_PLAYING as Number = 1;
    var STATE_OVER as Number = 2;

    var state as Number = 0;
    var score as Number = 0;
    var lives as Number = 3;
    var level as Number = 1;

    // Compass heading (degrees, 0=north, clockwise)
    var headingDeg as Float = 0.0f;

    // Targets
    var targets as Array<Target?> = new Array<Target?>[6];
    var targetCount as Number = 0;

    // Timing
    var tickCount as Number = 0;
    var spawnInterval as Number = 30;
    var shotCooldown as Number = 0;
    var shotTicks as Number = 0;
    var hitFlash as Number = 0;

    // The arrow is FIXED at 0 degrees (top of screen)
    // Targets rotate based on heading offset
    // A target at world angle 90 (east) appears at screen angle (90 - heading)
    // When heading=90 (user faces east), that target appears at 0 (top) = aligned with arrow

    var HIT_TOLERANCE as Number = 22;

    function initialize() {
        reset();
    }

    function reset() as Void {
        score = 0;
        lives = 3;
        level = 1;
        tickCount = 0;
        spawnInterval = 30;
        targetCount = 0;
        shotCooldown = 0;
        shotTicks = 0;
        hitFlash = 0;
        for (var i = 0; i < 6; i++) {
            targets[i] = null;
        }
    }

    function start() as Void {
        state = STATE_PLAYING;
        reset();
    }

    function setHeadingRad(headingRad as Float) as Void {
        headingDeg = Math.toDegrees(headingRad).toFloat();
        if (headingDeg < 0.0f) { headingDeg += 360.0f; }
        if (headingDeg >= 360.0f) { headingDeg -= 360.0f; }
    }

    function setHeadingDeg(deg as Float) as Void {
        headingDeg = deg;
    }

    // Get the screen angle of a target (where it appears on display)
    // Arrow is fixed at 0 (top). Targets rotate opposite to heading.
    function getScreenAngle(worldAngle as Float) as Float {
        var screen = worldAngle - headingDeg;
        if (screen < 0.0f) { screen += 360.0f; }
        if (screen >= 360.0f) { screen -= 360.0f; }
        return screen;
    }

    function tick() as Void {
        if (state != STATE_PLAYING) { return; }

        tickCount++;

        if (shotTicks > 0) { shotTicks--; }
        if (hitFlash > 0) { hitFlash--; }
        if (shotCooldown > 0) { shotCooldown--; }

        // Move targets inward every other tick
        if (tickCount % 2 == 0) {
            for (var i = 0; i < 6; i++) {
                var t = targets[i];
                if (t != null && t.alive) {
                    t.radius -= t.speed;
                    if (t.radius <= 10) {
                        t.alive = false;
                        targets[i] = null;
                        targetCount--;
                        lives--;
                        // Vibrate on losing a life
                        _vibrate(1);
                        if (lives <= 0) {
                            lives = 0;
                            state = STATE_OVER;
                            // Long vibrate on game over
                            _vibrate(3);
                            return;
                        }
                    }
                }
            }
        }

        if (tickCount % spawnInterval == 0) {
            spawnTarget();
        }

        // Progressive difficulty
        var newLevel = (score / 5) + 1;
        if (newLevel > level) {
            level = newLevel;
            // Spawn faster (min interval 6)
            if (spawnInterval > 6) {
                spawnInterval -= 2;
            }
        }
    }

    function spawnTarget() as Void {
        if (targetCount >= 6) { return; }

        for (var i = 0; i < 6; i++) {
            if (targets[i] == null) {
                var angle = (Math.rand() % 360).toFloat();

                // Arc gets narrower at higher levels (harder to hit)
                var baseSpan = 35;
                if (level > 3) { baseSpan = 28; }
                if (level > 6) { baseSpan = 22; }
                if (level > 10) { baseSpan = 18; }
                var span = baseSpan + (Math.rand() % 15);

                var t = new Target(angle, span);

                // Speed increases with level
                if (level >= 8) {
                    t.speed = 3;
                } else if (level >= 4) {
                    t.speed = 2;
                } else {
                    t.speed = 1;
                }

                targets[i] = t;
                targetCount++;
                return;
            }
        }
    }

    // Shoot — the arrow is always at screen angle 0 (top)
    // Hit if any target's screen angle is near 0
    function shoot() as Void {
        if (state != STATE_PLAYING) { return; }
        if (shotCooldown > 0) { return; }

        shotTicks = 4;
        shotCooldown = 3;

        var bestIdx = -1;
        var bestDiff = 999.0f;

        for (var i = 0; i < 6; i++) {
            var t = targets[i];
            if (t != null && t.alive) {
                // How far is this target from the arrow (screen angle 0)?
                var screenA = getScreenAngle(t.angle);
                var diff = screenA;
                if (diff > 180.0f) { diff = 360.0f - diff; }
                var halfSpan = t.arcSpan.toFloat() / 2.0f;
                if (diff < halfSpan + HIT_TOLERANCE && diff < bestDiff) {
                    bestDiff = diff;
                    bestIdx = i;
                }
            }
        }

        if (bestIdx >= 0) {
            targets[bestIdx] = null;
            targetCount--;
            score += 1;
            hitFlash = 3;
            // Short vibrate on hit
            _vibrate(1);
        }
    }

    // Vibrate the watch. count = number of short pulses.
    private function _vibrate(count as Number) as Void {
        if (Attention has :vibrate) {
            var vibeData = new Array<Attention.VibeProfile>[count];
            for (var i = 0; i < count; i++) {
                vibeData[i] = new Attention.VibeProfile(50, 100);
            }
            Attention.vibrate(vibeData);
        }
    }
}
