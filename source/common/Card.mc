import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// The one end-of-game, win and pause screen for every game, in arcade style:
// a black screen in a thin blue double frame, SCORE / HI at the top, a big
// pixel-font title with a highlight and a hard shadow, and two short lines.
(:extendedCode)
module Card {

    // Color schemes, by index: face, highlight, shadow.
    const LOSE = 0;
    const WIN = 1;
    const PAUSE = 2;
    const EVEN = 3;
    const FACE = [0xFF5555, 0xFFAA00, 0x00AAFF, 0xAAAAAA]; // light red stays visible on monochrome screens
    const HIGH = [0xFFAA00, 0xFFFF55, 0x55FFFF, 0xFFFFFF];
    const SHADE = [0xAA0000, 0xAA5500, 0x0055AA, 0x555555];


    // Score games: SCORE and HI at the top, NEW HI-SCORE when this run set it.
    function score(dc as Graphics.Dc, title as String, scheme as Number, score as Number, best as Number) as Void {
        draw(dc, title, scheme, score > 0 && score >= best ? "NEW HI-SCORE!" : null, null);
        var w = dc.getWidth();
        var f = Graphics.FONT_TINY;
        var parts = ["SCORE ", score.toString(), "   HI ", best.toString()];
        var total = 0;
        for (var i = 0; i < 4; i++) {
            total += dc.getTextWidthInPixels(parts[i], f);
        }
        var x = (w - total) / 2;
        var y = at(dc, BoardMetrics.isRoundScreen() ? 18 : 12);
        for (var i = 0; i < 4; i++) {
            dc.setColor(i % 2 == 0 ? 0xFFFF55 : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, y, f, parts[i], Graphics.TEXT_JUSTIFY_LEFT);
            x += dc.getTextWidthInPixels(parts[i], f);
        }
    }

    function pause(dc as Graphics.Dc) as Void {
        draw(dc, "Paused", PAUSE, "ENTER: RESUME", "BACK: EXIT");
    }

    // a is drawn in yellow and b in cyan under the title; both are optional.
    //
    function draw(dc as Graphics.Dc, title as String, scheme as Number, a as String?, b as String?) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var u = w / 90;
        if (u < 2) { u = 2; }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        // Thin blue double frame: rings on round screens, a box with corner squares otherwise.
        dc.setColor(0x0055FF, Graphics.COLOR_TRANSPARENT);
        if (BoardMetrics.isRoundScreen()) {
            dc.drawCircle(cx, h / 2, cx - u);
            dc.drawCircle(cx, h / 2, cx - u - 1);
            dc.setColor(0x55AAFF, Graphics.COLOR_TRANSPARENT);
            dc.drawCircle(cx, h / 2, cx - u * 3);
        } else {
            var m = u * 2;
            dc.drawRectangle(m, m, w - m * 2, h - m * 2);
            dc.drawRectangle(m + 1, m + 1, w - m * 2 - 2, h - m * 2 - 2);
            dc.setColor(0x55AAFF, Graphics.COLOR_TRANSPARENT);
            dc.drawRectangle(m + u * 2, m + u * 2, w - m * 2 - u * 4, h - m * 2 - u * 4);
            for (var i = 0; i < 4; i++) {
                var x = i % 2 == 0 ? m - u : w - m - u * 2;
                var y = i < 2 ? m - u : h - m - u * 2;
                dc.fillRectangle(x, y, u * 3, u * 3);
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(x + u, y + u, u, u);
                dc.setColor(0x55AAFF, Graphics.COLOR_TRANSPARENT);
            }
        }

        bigTitle(dc, title.toUpper(), cx, at(dc, 42), w, u, scheme);

        var y = at(dc, 57);
        if (a != null) {
            dc.setColor(0xFFFF55, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, y, Graphics.FONT_TINY, a.toUpper(), Graphics.TEXT_JUSTIFY_CENTER);
        }
        if (b != null) {
            dc.setColor(0x55FFFF, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, y + dc.getFontHeight(Graphics.FONT_TINY), Graphics.FONT_XTINY, b.toUpper(), Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    // The y at pct percent of the free height: below the round subscreen on
    // watches that have one (Instinct), so nothing is drawn under it.
    function at(dc as Graphics.Dc, pct as Number) as Number {
        var top = 0;
        if (WatchUi has :getSubscreen) {
            var sub = WatchUi.getSubscreen();
            if (sub != null) {
                top = sub.y + sub.height;
            }
        }
        return top + (dc.getHeight() - top) * pct / 100;
    }

    // Big pixel-font title centered on cy, split in two lines when one line
    // would be too small. Left out of the 64KB watches (see monkey.jungle).
    (:extraGames)
    function bigTitle(dc as Graphics.Dc, t as String, cx as Number, cy as Number, w as Number, u as Number, scheme as Number) as Void {
        var lines = [t];
        var p = (w - u * 12) / (t.length() * 6);
        var space = t.find(" ");
        if (p < w / 60 && space != null) {
            lines = [t.substring(0, space), t.substring(space + 1, t.length())];
            p = (w - u * 12) / ((space > t.length() - space ? space : t.length() - space) * 6);
        }
        if (p > w / 36) { p = w / 36; }
        if (p < 1) { p = 1; }
        var n = lines.size();
        var y = cy - (n * 10 - 3) * p / 2;
        for (var i = 0; i < n; i++) {
            var s = lines[i] as String;
            pixelText(dc, s, cx - (s.length() * 6 - 1) * p / 2, y, p, scheme);
            y += p * 10;
        }
    }

    // The 64KB watches: the same title in the large system font.
    (:noExtraGames)
    function bigTitle(dc as Graphics.Dc, t as String, cx as Number, cy as Number, w as Number, u as Number, scheme as Number) as Void {
        var just = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(SHADE[scheme], Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx + u, cy + u, Graphics.FONT_LARGE, t, just);
        dc.setColor(FACE[scheme], Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, cy, Graphics.FONT_LARGE, t, just);
    }

    // Draws s (upper case) with a 5x7 pixel font, p screen pixels per font
    // pixel: first every shadow, then every face with a highlight on its top
    // edge. Each glyph is 7 rows; each row's 5 bits are stored as (char - 48).
    (:extraGames)
    function pixelText(dc as Graphics.Dc, s as String, x0 as Number, y0 as Number, p as Number, scheme as Number) as Void {
        var font = "ABCDEFGHIJKLMNOPQRSTUVWXYZ12!'-";
        var g = ">AAOAAANAANAAN>A@@@A>NAAAAANO@@N@@OO@@N@@@>A@GAA?AAAOAAA>44444>72222B<ABDHDBA@@@@@@OAKEEAAAAAIECAA>AAAAA>NAAN@@@>AAAEB=NAANDBA?@@>11NO444444AAAAAA>AAAAA:4AAAEEE:AA:4:AAAA:4444O1248@O4<4444>>A1248O44444044480000000O000".toCharArray();
        var chars = s.toCharArray();
        var d = p / 2 + 1;
        for (var pass = 0; pass < 2; pass++) {
            for (var c = 0; c < chars.size(); c++) {
                var k = font.find(chars[c].toString());
                if (k == null) { continue; }
                for (var r = 0; r < 7; r++) {
                    var bits = g[k * 7 + r].toNumber() - 48;
                    for (var col = 0; col < 5; col++) {
                        if (((bits >> (4 - col)) & 1) == 1) {
                            var x = x0 + (c * 6 + col) * p;
                            var y = y0 + r * p;
                            if (pass == 0) {
                                dc.setColor(SHADE[scheme], Graphics.COLOR_TRANSPARENT);
                                dc.fillRectangle(x + d, y + d, p, p);
                            } else {
                                dc.setColor(FACE[scheme], Graphics.COLOR_TRANSPARENT);
                                dc.fillRectangle(x, y, p, p);
                                if (p > 2) {
                                    dc.setColor(HIGH[scheme], Graphics.COLOR_TRANSPARENT);
                                    dc.fillRectangle(x, y, p, p / 3);
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
