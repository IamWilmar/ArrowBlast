import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class ArrowBlastApp extends Application.AppBase {

    private var _engine as GameEngine?;
    private var _compass as TiltCompass?;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        _engine = new GameEngine();
        // One compass for the whole session — calibration survives replays
        _compass = new TiltCompass();
        var engine = _engine as GameEngine;
        engine.difficulty = Scores.load(engine);
    }

    function onStop(state as Dictionary?) as Void {
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var engine = _engine as GameEngine;
        var compass = _compass as TiltCompass;
        return [ new ArrowBlastView(engine, compass), new ArrowBlastDelegate(engine, compass) ];
    }
}

function getApp() as ArrowBlastApp {
    return Application.getApp() as ArrowBlastApp;
}
