import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class ArrowBlastApp extends Application.AppBase {

    private var _engine as GameEngine?;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        _engine = new GameEngine();
    }

    function onStop(state as Dictionary?) as Void {
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var engine = _engine as GameEngine;
        return [ new ArrowBlastView(engine), new ArrowBlastDelegate(engine) ];
    }
}

function getApp() as ArrowBlastApp {
    return Application.getApp() as ArrowBlastApp;
}
