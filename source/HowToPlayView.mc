import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Two-page instructions screen, reached from the menu with DOWN.
class HowToPlayView extends WatchUi.View {

    var page as Number = 0;

    const CX = 88;

    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        Ui.banner(dc, "HOW TO PLAY");
        Ui.bubbleRing(dc);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(144, 30, Graphics.FONT_XTINY, (page + 1).toString() + "/2",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        if (page == 0) {
            // Mini arena diagram: target arc up top, fixed arrow, rotate hints
            var cy = 76;
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawCircle(CX, cy, 28);

            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(3);
            dc.drawArc(CX, cy, 28, Graphics.ARC_COUNTER_CLOCKWISE, 60, 120);
            dc.setPenWidth(2);
            dc.drawLine(CX, cy, CX, cy - 18);
            dc.drawLine(CX, cy - 18, CX - 4, cy - 12);
            dc.drawLine(CX, cy - 18, CX + 4, cy - 12);
            dc.setPenWidth(1);

            // Rotation hints on both sides
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(CX, cy, 38, Graphics.ARC_COUNTER_CLOCKWISE, 150, 210);
            dc.drawArc(CX, cy, 38, Graphics.ARC_COUNTER_CLOCKWISE, 330, 30);

            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(CX, 114, Graphics.FONT_XTINY, "TURN BODY TO AIM", Graphics.TEXT_JUSTIFY_CENTER);
            dc.drawText(CX, 128, Graphics.FONT_XTINY, "SELECT = SHOOT", Graphics.TEXT_JUSTIFY_CENTER);
        } else {
            Ui.pill(dc, 14, 38, 32, 16, "x2", Graphics.FONT_XTINY, true);
            Ui.pill(dc, 14, 60, 32, 16, "x3", Graphics.FONT_XTINY, true);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(54, 46, Graphics.FONT_XTINY, "5 HIT STREAK", Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.drawText(54, 68, Graphics.FONT_XTINY, "10 HIT STREAK", Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

            // Bonus target icon: double arc
            dc.setPenWidth(3);
            dc.drawArc(30, 100, 10, Graphics.ARC_COUNTER_CLOCKWISE, 30, 150);
            dc.setPenWidth(1);
            dc.drawArc(30, 100, 14, Graphics.ARC_COUNTER_CLOCKWISE, 30, 150);
            dc.drawText(54, 92, Graphics.FONT_XTINY, "= 3 POINTS", Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(CX, 110, Graphics.FONT_XTINY, "A MISS RESETS STREAK", Graphics.TEXT_JUSTIFY_CENTER);
            dc.drawText(CX, 124, Graphics.FONT_XTINY, "KEEP ARCS FROM CENTER", Graphics.TEXT_JUSTIFY_CENTER);
        }

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(CX, 142, Graphics.FONT_XTINY, "SELECT PAGE  BACK EXIT", Graphics.TEXT_JUSTIFY_CENTER);
    }
}

class HowToPlayDelegate extends WatchUi.BehaviorDelegate {
    private var _view as HowToPlayView;

    function initialize(view as HowToPlayView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onSelect() as Boolean {
        _view.page = (_view.page + 1) % 2;
        WatchUi.requestUpdate();
        return true;
    }

    function onNextPage() as Boolean {
        _view.page = (_view.page + 1) % 2;
        WatchUi.requestUpdate();
        return true;
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        return true;
    }
}
