import Toybox.Attention;
import Toybox.Lang;
import Toybox.Math;

class Target {
    var angle as Float;      // base angle in world space (0-359)
    var radius as Number;    // distance from center (shrinks over time), 82=edge
    var arcSpan as Number;   // how wide the arc is in degrees
    var speed as Number = 1; // how fast it moves inward (increases with level)
    var alive as Boolean = true;
    var isBonus as Boolean = false; // rare double-arc target worth 3 points

    function initialize(a as Float, span as Number) {
        angle = a;
        arcSpan = span;
        radius = 82;
        alive = true;
    }
}

class GameEngine {

    var state as Number = GameState.MENU;
    var score as Number = 0;
    var lives as Number = 3;
    var level as Number = 1;

    // Difficulty (index into the Difficulty tables)
    var difficulty as Number = 1;
    var diffSel as Number = 1;
    var maxLives as Number = 3;
    var hitTolerance as Number = 22;
    var spawnMin as Number = 6;

    // Pause menu selection: 0=Resume, 1=Quit
    var pauseSel as Number = 0;

    // Best-score caches, filled from Storage at app start
    var bestScores as Array<Number> = [0, 0, 0] as Array<Number>;
    var bestLevels as Array<Number> = [0, 0, 0] as Array<Number>;
    var newBest as Boolean = false;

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

    // Countdown before play (engine ticks ~10/s)
    var countdownTicks as Number = 0;
    var goTicks as Number = 0;

    // Streak scoring and session stats
    var streak as Number = 0;
    var bestStreak as Number = 0;
    var multiplier as Number = 1;
    var shotsFired as Number = 0;
    var hits as Number = 0;

    // Juice timers
    var levelFlash as Number = 0;
    var missTicks as Number = 0;

    // The arrow is FIXED at 0 degrees (top of screen)
    // Targets rotate based on heading offset
    // A target at world angle 90 (east) appears at screen angle (90 - heading)
    // When heading=90 (user faces east), that target appears at 0 (top) = aligned with arrow

    function initialize() {
        reset();
    }

    function reset() as Void {
        score = 0;
        level = 1;
        tickCount = 0;
        targetCount = 0;
        lives = Difficulty.LIVES[difficulty];
        maxLives = lives;
        hitTolerance = Difficulty.HIT_TOL[difficulty];
        spawnInterval = Difficulty.SPAWN_START[difficulty];
        spawnMin = Difficulty.SPAWN_MIN[difficulty];
        shotCooldown = 0;
        shotTicks = 0;
        hitFlash = 0;
        streak = 0;
        bestStreak = 0;
        multiplier = 1;
        shotsFired = 0;
        hits = 0;
        levelFlash = 0;
        missTicks = 0;
        goTicks = 0;
        newBest = false;
        for (var i = 0; i < 6; i++) {
            targets[i] = null;
        }
    }

    function start() as Void {
        state = GameState.PLAYING;
        reset();
    }

    function beginCountdown() as Void {
        reset();
        countdownTicks = 30;
        state = GameState.COUNTDOWN;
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
        if (state == GameState.COUNTDOWN) {
            countdownTicks--;
            if (countdownTicks > 0 && countdownTicks % 10 == 0) {
                Sfx.countTick();
            }
            if (countdownTicks <= 0) {
                state = GameState.PLAYING;
                goTicks = 6;
                Sfx.go();
            }
            return;
        }
        if (state != GameState.PLAYING) { return; }

        tickCount++;

        if (shotTicks > 0) { shotTicks--; }
        if (hitFlash > 0) { hitFlash--; }
        if (shotCooldown > 0) { shotCooldown--; }
        if (goTicks > 0) { goTicks--; }
        if (levelFlash > 0) { levelFlash--; }
        if (missTicks > 0) { missTicks--; }

        // Move targets inward every tick
        for (var i = 0; i < 6; i++) {
            var t = targets[i];
            if (t != null && t.alive) {
                t.radius -= t.speed;
                if (t.radius <= 10) {
                    t.alive = false;
                    targets[i] = null;
                    targetCount--;
                    lives--;
                    streak = 0;
                    multiplier = 1;
                    // Vibrate on losing a life
                    Sfx.vibrate(1);
                    if (lives <= 0) {
                        lives = 0;
                        _endGame();
                        return;
                    }
                }
            }
        }

        // Never leave the arena empty — spawn immediately
        if (targetCount == 0 || tickCount % spawnInterval == 0) {
            spawnTarget();
        }

        // Progressive difficulty — driven by hits so the streak
        // multiplier can't distort the pacing
        var newLevel = (hits / 5) + 1;
        if (newLevel > level) {
            level = newLevel;
            levelFlash = 12;
            Sfx.levelUp();
            // Spawn faster, floor set by difficulty
            if (spawnInterval > spawnMin) {
                spawnInterval -= 2;
                if (spawnInterval < spawnMin) { spawnInterval = spawnMin; }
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
                var span = baseSpan + Difficulty.SPAN_BONUS[difficulty] + (Math.rand() % 15);
                if (span < 14) { span = 14; }

                var t = new Target(angle, span);

                // Rare bonus target worth 3 points, from level 2 on
                if (level >= 2 && (Math.rand() % 100) < 12) {
                    t.isBonus = true;
                }

                // Speed increases with level; thresholds set by difficulty
                if (level >= Difficulty.SPEED3_LVL[difficulty]) {
                    t.speed = 3;
                } else if (level >= Difficulty.SPEED2_LVL[difficulty]) {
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
        if (state != GameState.PLAYING) { return; }
        if (shotCooldown > 0) { return; }

        shotTicks = 4;
        shotCooldown = 3;
        shotsFired++;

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
                if (diff < halfSpan + hitTolerance && diff < bestDiff) {
                    bestDiff = diff;
                    bestIdx = i;
                }
            }
        }

        if (bestIdx >= 0) {
            var hitTarget = targets[bestIdx] as Target;
            targets[bestIdx] = null;
            targetCount--;
            hits++;
            streak++;
            if (streak > bestStreak) { bestStreak = streak; }
            multiplier = (streak >= 10) ? 3 : ((streak >= 5) ? 2 : 1);
            score += (hitTarget.isBonus ? 3 : 1) * multiplier;
            hitFlash = 3;
            // Short vibrate on hit
            Sfx.vibrate(1);
            Sfx.hit();
        } else {
            streak = 0;
            multiplier = 1;
            missTicks = 4;
            Sfx.miss();
        }
    }

    function accuracyPct() as Number {
        return (shotsFired > 0) ? ((hits * 100) / shotsFired) : 0;
    }

    private function _endGame() as Void {
        state = GameState.OVER;
        newBest = score > bestScores[difficulty];
        var betterLevel = level > bestLevels[difficulty];
        if (newBest || betterLevel) {
            if (newBest) { bestScores[difficulty] = score; }
            if (betterLevel) { bestLevels[difficulty] = level; }
            Scores.save(difficulty, bestScores[difficulty], bestLevels[difficulty]);
        }
        // Long vibrate on game over
        Sfx.vibrate(3);
        if (newBest) {
            Sfx.newBest();
        } else {
            Sfx.gameOver();
        }
    }

    // Highest score across all difficulties (for the menu)
    function bestOverall() as Number {
        var best = bestScores[0];
        if (bestScores[1] > best) { best = bestScores[1]; }
        if (bestScores[2] > best) { best = bestScores[2]; }
        return best;
    }
}
