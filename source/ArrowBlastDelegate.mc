import Toybox.Lang;
import Toybox.WatchUi;

class ArrowBlastDelegate extends WatchUi.BehaviorDelegate {

    private var _engine as GameEngine;

    function initialize(engine as GameEngine) {
        BehaviorDelegate.initialize();
        _engine = engine;
    }

    function onSelect() as Boolean {
        if (_engine.state == _engine.STATE_MENU || _engine.state == _engine.STATE_OVER) {
            // Go to calibration screen before starting game
            var compass = new TiltCompass();
            var calView = new CalibrateView(_engine, compass);
            var calDelegate = new CalibrateDelegate(_engine, compass);
            WatchUi.pushView(calView, calDelegate, WatchUi.SLIDE_LEFT);
        } else {
            _engine.shoot();
        }
        WatchUi.requestUpdate();
        return true;
    }

    // UP button — open compass debug screen
    function onPreviousPage() as Boolean {
        if (_engine.state == _engine.STATE_MENU) {
            var compassView = new CompassDebugView();
            WatchUi.pushView(compassView, new CompassDebugDelegate(compassView), WatchUi.SLIDE_UP);
            return true;
        }
        return false;
    }

    function onBack() as Boolean {
        if (_engine.state == _engine.STATE_PLAYING) {
            _engine.state = _engine.STATE_MENU;
            WatchUi.requestUpdate();
            return true;
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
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
