import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;

// Shared look for the games. Only (:richGfx) code calls it; low-memory watches
// keep each game's original (:plainGfx) drawing (see monkey.jungle).
(:extendedCode)
module Gfx {

    // Lit playing surface, with a rim ring on round screens.
    (:richGfx)
    function bg(dc as Graphics.Dc, base as Number, light as Number) as Void {
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        dc.setColor(base, base);
        dc.clear();
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(light, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(w / 2, h / 2, w * 2 / 5);
        if (!Xmas.scene(dc) && System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_ROUND) {
            dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(3);
            dc.drawCircle(w / 2, h / 2, w / 2 - 2);
            dc.setPenWidth(1);
        }
    }

    // Fixed scattered stars for the space games.
    (:richGfx)
    function stars(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        for (var i = 1; i <= 30; i++) {
            dc.fillCircle((i * 97) % w, (i * 57 + i * i * 13) % h, i % 7 == 0 ? 2 : 1);
        }
    }

    // Raised rounded block: shadow, highlight edge, face.
    (:richGfx)
    function tile(dc as Graphics.Dc, x as Numeric, y as Numeric, w as Numeric, h as Numeric, color as Number, light as Number, dark as Number) as Void {
        var d = (w < h ? w : h) / 12 + 1;
        if (d > 4) {
            d = 4;
        }
        var r = d * 2;
        dc.setColor(dark, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x, y, w, h, r);
        dc.setColor(light, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x, y, w - d, h - d, r);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x + d, y + d, w - d * 2, h - d * 2, r);
        if (w >= 8 && h >= 8 && Xmas.on()) {
            // Snow lying on the block, with one drip.
            var cap = h >= 40 ? 5 : h / 8 + 1;
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(x, y, w - d, cap, cap / 2);
            dc.fillCircle(x + w / 4, y + cap, cap / 2 + 1);
        }
    }

    // Shiny ball or disc: drop shadow, dark edge, face and a glint.
    (:richGfx)
    function orb(dc as Graphics.Dc, x as Numeric, y as Numeric, r as Numeric, color as Number, light as Number, dark as Number) as Void {
        var d = r / 6 + 1;
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x + d, y + d, r);
        dc.setColor(dark, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, r);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x - d / 2, y - d / 2, r - d);
        dc.setColor(light, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x - r / 3, y - r / 3, r / 5 + 1);
        if (r >= 6) {
            Xmas.draw(dc, :cap, x - r, y - r, r * 2, r * 2);
        }
    }

    // Text on a dark pill, centered on (x, y).
    (:richGfx)
    function plate(dc as Graphics.Dc, x as Numeric, y as Numeric, font as Graphics.FontDefinition, text as String, color as Number) as Void {
        var h = dc.getFontHeight(font);
        var w = dc.getTextWidthInPixels(text, font) + h / 2;
        dc.setColor(Xmas.color(Graphics.COLOR_BLACK, 0x550000), Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x - w / 2, y - h / 2, w, h, h / 3);
        if (Xmas.on()) {
            dc.setColor(0xFFAA00, Graphics.COLOR_TRANSPARENT);
            dc.drawRoundedRectangle(x - w / 2, y - h / 2, w, h, h / 3);
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
