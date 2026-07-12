import Toybox.Application;
import Toybox.Lang;

// Game flow states rendered by ArrowBlastView.
module GameState {
    const MENU = 0;
    const DIFFICULTY = 1;
    const COUNTDOWN = 2;
    const PLAYING = 3;
    const PAUSED = 4;
    const OVER = 5;
}

// Difficulty tuning. Index: 0=Easy, 1=Normal, 2=Hard.
// Scales the level-progression curves; does not replace them.
module Difficulty {
    const NAMES = ["EASY", "NORMAL", "HARD"] as Array<String>;
    const LIVES = [4, 3, 2] as Array<Number>;
    const HIT_TOL = [28, 22, 16] as Array<Number>;
    const SPAWN_START = [30, 24, 18] as Array<Number>;
    const SPAWN_MIN = [8, 6, 4] as Array<Number>;
    const SPAN_BONUS = [8, 0, -5] as Array<Number>;
    const SPEED2_LVL = [5, 4, 3] as Array<Number>;
    const SPEED3_LVL = [10, 8, 6] as Array<Number>;
}

// Persistent best scores. Read once at app start into the engine's
// caches — never call Storage.getValue from onUpdate (runs at 40fps).
module Scores {

    // Fills engine.bestScores/bestLevels and returns the last-used difficulty
    function load(engine as GameEngine) as Number {
        for (var d = 0; d < 3; d++) {
            var s = Application.Storage.getValue("bestScore" + d.toString());
            engine.bestScores[d] = (s != null) ? (s as Number) : 0;
            var l = Application.Storage.getValue("bestLevel" + d.toString());
            engine.bestLevels[d] = (l != null) ? (l as Number) : 0;
        }
        var last = Application.Storage.getValue("lastDiff");
        return (last != null) ? (last as Number) : 1;
    }

    function save(d as Number, score as Number, level as Number) as Void {
        Application.Storage.setValue("bestScore" + d.toString(), score);
        Application.Storage.setValue("bestLevel" + d.toString(), level);
    }

    function saveLastDiff(d as Number) as Void {
        Application.Storage.setValue("lastDiff", d);
    }
}
