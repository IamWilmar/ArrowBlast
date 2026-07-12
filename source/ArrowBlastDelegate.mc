import Toybox.Lang;
import Toybox.WatchUi;

class ArrowBlastDelegate extends WatchUi.BehaviorDelegate {

    private var _engine as GameEngine;
    private var _compass as TiltCompass;

    function initialize(engine as GameEngine, compass as TiltCompass) {
        BehaviorDelegate.initialize();
        _engine = engine;
        _compass = compass;
    }

    function onSelect() as Boolean {
        var s = _engine.state;
        if (s == GameState.MENU) {
            _engine.diffSel = _engine.difficulty;
            _engine.state = GameState.DIFFICULTY;
        } else if (s == GameState.DIFFICULTY) {
            _engine.difficulty = _engine.diffSel;
            Scores.saveLastDiff(_engine.diffSel);
            if (_compass.isCalibrated) {
                _engine.beginCountdown();
            } else {
                var calView = new CalibrateView(_engine, _compass);
                var calDelegate = new CalibrateDelegate(_engine, _compass);
                WatchUi.pushView(calView, calDelegate, WatchUi.SLIDE_LEFT);
            }
        } else if (s == GameState.PLAYING) {
            _engine.shoot();
        } else if (s == GameState.PAUSED) {
            if (_engine.pauseSel == 0) {
                _engine.state = GameState.PLAYING;
            } else {
                _engine.state = GameState.MENU;
            }
        } else if (s == GameState.OVER) {
            // Retry: same difficulty, no recalibration
            _engine.beginCountdown();
        }
        WatchUi.requestUpdate();
        return true;
    }

    function onBack() as Boolean {
        var s = _engine.state;
        if (s == GameState.PLAYING) {
            _engine.pauseSel = 0;
            _engine.state = GameState.PAUSED;
        } else if (s == GameState.PAUSED) {
            _engine.state = GameState.PLAYING;
        } else if (s == GameState.DIFFICULTY || s == GameState.COUNTDOWN || s == GameState.OVER) {
            _engine.state = GameState.MENU;
        } else {
            // On the root menu, let the system exit the app
            return false;
        }
        WatchUi.requestUpdate();
        return true;
    }

    function onPreviousPage() as Boolean {
        var s = _engine.state;
        if (s == GameState.DIFFICULTY) {
            _engine.diffSel = (_engine.diffSel + 2) % 3;
        } else if (s == GameState.PAUSED) {
            _engine.pauseSel = 1 - _engine.pauseSel;
        } else {
            return false;
        }
        WatchUi.requestUpdate();
        return true;
    }

    function onNextPage() as Boolean {
        var s = _engine.state;
        if (s == GameState.MENU) {
            var helpView = new HowToPlayView();
            WatchUi.pushView(helpView, new HowToPlayDelegate(helpView), WatchUi.SLIDE_UP);
        } else if (s == GameState.DIFFICULTY) {
            _engine.diffSel = (_engine.diffSel + 1) % 3;
        } else if (s == GameState.PAUSED) {
            _engine.pauseSel = 1 - _engine.pauseSel;
        } else {
            return false;
        }
        WatchUi.requestUpdate();
        return true;
    }

    // Hidden diagnostics: long-press UP (MENU) on the main menu
    function onMenu() as Boolean {
        if (_engine.state == GameState.MENU) {
            var compassView = new CompassDebugView();
            WatchUi.pushView(compassView, new CompassDebugDelegate(compassView), WatchUi.SLIDE_UP);
            return true;
        }
        return false;
    }
}

class CompassDebugDelegate extends WatchUi.BehaviorDelegate {
    private var _view as CompassDebugView;

    function initialize(view as CompassDebugView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onSelect() as Boolean {
        _view.page = (_view.page + 1) % 2;
        WatchUi.requestUpdate();
        return true;
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        return true;
    }
}
