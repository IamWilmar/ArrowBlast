import Toybox.Graphics;
import Toybox.Lang;

// ArrowBlast design language for the 1-bit MIP display:
// solid inverted banners, filled selection pills, outlined plaques,
// a ring framing the subscreen bubble, and icon glyphs.
module Ui {

    // Solid white banner with black text, sized to clear the subscreen
    function banner(dc as Dc, text as String) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(4, 8, 104, 22, 4);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(56, 18, Graphics.FONT_XTINY, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Selection pill: solid white with black text when selected,
    // thin outline with white text when not
    function pill(dc as Dc, x as Number, y as Number, w as Number, h as Number,
                  text as String, font as Graphics.FontDefinition, selected as Boolean) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x, y, w, h, h / 2);
        if (selected) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        } else {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(x + 1, y + 1, w - 2, h - 2, (h - 2) / 2);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        }
        dc.drawText(x + w / 2, y + h / 2, font, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Outlined chip with black interior — info that shouldn't shout
    function plaque(dc as Dc, x as Number, y as Number, w as Number, h as Number,
                    text as String, font as Graphics.FontDefinition) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x, y, w, h, 4);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x + 1, y + 1, w - 2, h - 2, 3);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + w / 2, y + h / 2, font, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Ring framing the physical top-right subscreen
    function bubbleRing(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        dc.drawCircle(144, 30, 26);
        dc.setPenWidth(1);
    }

    // Small heart (~12px wide); hollow marks a lost life
    function heart(dc as Dc, x as Number, y as Number, filled as Boolean) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        if (filled) {
            dc.fillCircle(x - 3, y - 2, 3);
            dc.fillCircle(x + 3, y - 2, 3);
            for (var i = -5; i <= 5; i++) {
                dc.drawLine(x + i, y, x, y + 6);
            }
        } else {
            dc.drawCircle(x - 3, y - 2, 3);
            dc.drawCircle(x + 3, y - 2, 3);
            dc.drawLine(x - 6, y, x, y + 6);
            dc.drawLine(x + 6, y, x, y + 6);
        }
    }
}
