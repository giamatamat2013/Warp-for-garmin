import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;

// Christmas look, December 1 to January 6. Built only for API 5.1+ (see
// monkey.jungle): there XmasArt is extended code, paged in only when called, so
// off season nothing but this small gate sits in the heap.
(:xmas)
module Xmas {
    var season as Boolean? = null;

    function on() as Boolean {
        if (season == null) {
            var now = Time.Gregorian.info(Time.now(), Time.FORMAT_SHORT);
            var month = now.month as Number;
            season = month == 12 || (month == 1 && now.day <= 6);
        }
        return season as Boolean;
    }

    function color(normal as Number, festive as Number) as Number {
        return on() ? festive : normal;
    }

    // Draws a Christmas sprite filling the box. False off season, so the caller
    // draws its usual shape.
    function draw(dc as Graphics.Dc, kind as Symbol, x as Numeric, y as Numeric, w as Numeric, h as Numeric) as Boolean {
        if (!on()) {
            return false;
        }
        // Off-screen pipes can have no height at all, which crashes the pen width.
        if (w >= 1 && h >= 1) {
            XmasArt.draw(dc, kind, x.toNumber(), y.toNumber(), w.toNumber(), h.toNumber());
        }
        return true;
    }

    // The snowy backdrop, for screens that do not go through Gfx.bg.
    // dark backing so bottom labels stay readable over the snow
    function backing(dc as Graphics.Dc, x as Numeric, y as Numeric, font as Graphics.FontDefinition, text as String) as Void {
        if (on()) {
            var h = dc.getFontHeight(font);
            var w = dc.getTextWidthInPixels(text, font) + h / 2;
            dc.setColor(0x550000, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(x - w / 2, y - h / 2, w, h, h / 3);
        }
    }

    function scene(dc as Graphics.Dc) as Boolean {
        if (!on()) {
            return false;
        }
        XmasArt.scene(dc);
        return true;
    }
}

(:noXmas)
module Xmas {
    function on() as Boolean {
        return false;
    }

    function color(normal as Number, festive as Number) as Number {
        return normal;
    }

    function draw(dc as Graphics.Dc, kind as Symbol, x as Numeric, y as Numeric, w as Numeric, h as Numeric) as Boolean {
        return false;
    }

    function backing(dc as Graphics.Dc, x as Numeric, y as Numeric, font as Graphics.FontDefinition, text as String) as Void {}
    function scene(dc as Graphics.Dc) as Boolean {
        return false;
    }
}

(:xmas :extendedCode)
module XmasArt {
    const RED = 0xFF0000;
    const DK_RED = 0xAA0000;
    const GREEN = 0x00AA00;
    const DK_GREEN = 0x005500;
    const GOLD = 0xFFAA00;
    const WHITE = 0xFFFFFF;
    const ICE = 0xAAFFFF;
    const SHADE = 0x55AAFF;
    const YELLOW = 0xFFFF55;
    const ORANGE = 0xFF5500;
    const PINK = 0xFF5555;
    const SAND = 0xFFAA55;
    const BROWN = 0xAA5500;
    const SKIN = 0xFFAAAA;
    const BLACK = 0x000000;

    function fill(dc as Graphics.Dc, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
    }

    // Points are percentages of the box.
    function poly(dc as Graphics.Dc, x as Number, y as Number, w as Number, h as Number, color as Number, pts as Array<Number>) as Void {
        var out = [];
        for (var i = 0; i < pts.size(); i += 2) {
            out.add([x + pts[i] * w / 100, y + pts[i + 1] * h / 100]);
        }
        fill(dc, color);
        dc.fillPolygon(out as Array<[Numeric, Numeric]>);
    }

    function dot(dc as Graphics.Dc, x as Number, y as Number, w as Number, h as Number, color as Number, px as Number, py as Number, pr as Number) as Void {
        var r = (w < h ? w : h) * pr / 100;
        fill(dc, color);
        dc.fillCircle(x + px * w / 100, y + py * h / 100, r < 1 ? 1 : r);
    }

    function draw(dc as Graphics.Dc, kind as Symbol, x as Number, y as Number, w as Number, h as Number) as Void {
        if (kind == :tree) {
            tree(dc, x, y, w, h);
        } else if (kind == :gift) {
            poly(dc, x, y, w, h, DK_RED, [0, 28, 100, 28, 100, 100, 0, 100]);
            poly(dc, x, y, w, h, RED, [0, 28, 84, 28, 84, 88, 0, 88]);
            poly(dc, x, y, w, h, GOLD, [38, 28, 58, 28, 58, 100, 38, 100]);
            poly(dc, x, y, w, h, GOLD, [0, 26, 100, 26, 100, 42, 0, 42]);
            poly(dc, x, y, w, h, YELLOW, [38, 26, 48, 26, 48, 100, 38, 100]);
            poly(dc, x, y, w, h, GOLD, [48, 28, 14, 20, 18, 2, 34, 4]);
            poly(dc, x, y, w, h, GOLD, [48, 28, 82, 20, 78, 2, 62, 4]);
            dot(dc, x, y, w, h, YELLOW, 48, 24, 8);
        } else if (kind == :snowman) {
            fill(dc, BROWN);
            dc.drawLine(x + w * 30 / 100, y + h * 58 / 100, x, y + h * 40 / 100);
            dc.drawLine(x + w * 70 / 100, y + h * 58 / 100, x + w, y + h * 40 / 100);
            dot(dc, x, y, w, h, SHADE, 53, 73, 29);
            dot(dc, x, y, w, h, WHITE, 49, 71, 27);
            dot(dc, x, y, w, h, SHADE, 52, 36, 22);
            dot(dc, x, y, w, h, WHITE, 49, 34, 20);
            poly(dc, x, y, w, h, BLACK, [26, 17, 74, 17, 74, 22, 62, 22, 62, 0, 38, 0, 38, 22, 26, 22]);
            poly(dc, x, y, w, h, RED, [38, 13, 62, 13, 62, 17, 38, 17]);
            poly(dc, x, y, w, h, RED, [26, 47, 74, 47, 72, 56, 28, 56]);
            poly(dc, x, y, w, h, DK_RED, [62, 52, 74, 54, 78, 74, 66, 72]);
            dot(dc, x, y, w, h, BLACK, 41, 29, 4);
            dot(dc, x, y, w, h, BLACK, 58, 29, 4);
            poly(dc, x, y, w, h, ORANGE, [50, 33, 74, 39, 50, 42]);
            dot(dc, x, y, w, h, BLACK, 50, 66, 4);
            dot(dc, x, y, w, h, BLACK, 50, 79, 4);
        } else if (kind == :santa) {
            dot(dc, x, y, w, h, WHITE, 50, 62, 36);
            dot(dc, x, y, w, h, SKIN, 50, 47, 26);
            dot(dc, x, y, w, h, WHITE, 34, 74, 16);
            dot(dc, x, y, w, h, WHITE, 66, 74, 16);
            dot(dc, x, y, w, h, WHITE, 50, 82, 17);
            dot(dc, x, y, w, h, BLACK, 40, 45, 5);
            dot(dc, x, y, w, h, BLACK, 60, 45, 5);
            dot(dc, x, y, w, h, PINK, 30, 55, 6);
            dot(dc, x, y, w, h, PINK, 70, 55, 6);
            dot(dc, x, y, w, h, WHITE, 40, 63, 11);
            dot(dc, x, y, w, h, WHITE, 60, 63, 11);
            dot(dc, x, y, w, h, RED, 50, 56, 8);
            hat(dc, x, y, w, h * 2 / 5);
        } else if (kind == :hat) {
            hat(dc, x, y, w, h);
        } else if (kind == :deer) {
            fill(dc, GOLD);
            dc.setPenWidth(w / 14 + 1);
            for (var s = -1; s <= 1; s += 2) {
                var bx = x + w / 2 + s * w / 6;
                dc.drawLine(bx, y + h * 2 / 5, bx + s * w / 5, y);
                dc.drawLine(bx + s * w / 10, y + h / 5, bx + s * w / 3, y + h / 5);
                dc.drawLine(bx + s * w / 7, y + h / 9, bx + s * w / 20, y);
            }
            dc.setPenWidth(1);
            poly(dc, x, y, w, h, BROWN, [30, 52, 0, 40, 8, 62]);
            poly(dc, x, y, w, h, BROWN, [70, 52, 100, 40, 92, 62]);
            dot(dc, x, y, w, h, BROWN, 50, 60, 33);
            dot(dc, x, y, w, h, SAND, 50, 77, 22);
            dot(dc, x, y, w, h, WHITE, 38, 52, 9);
            dot(dc, x, y, w, h, WHITE, 62, 52, 9);
            dot(dc, x, y, w, h, BLACK, 39, 53, 5);
            dot(dc, x, y, w, h, BLACK, 61, 53, 5);
            dot(dc, x, y, w, h, RED, 50, 73, 13);
            dot(dc, x, y, w, h, WHITE, 46, 69, 4);
        } else if (kind == :sleigh) {
            // Seen from above: curled runners, red body, gift sack and Santa's hat.
            fill(dc, GOLD);
            dc.setPenWidth(2);
            dc.drawLine(x, y + 3, x, y + h);
            dc.drawLine(x + w - 1, y + 3, x + w - 1, y + h);
            dc.drawLine(x, y + 3, x + 4, y);
            dc.drawLine(x + w - 1, y + 3, x + w - 5, y);
            dc.setPenWidth(1);
            fill(dc, DK_RED);
            dc.fillRoundedRectangle(x + 2, y + h / 8, w - 4, h * 7 / 8, w / 3);
            fill(dc, RED);
            dc.fillRoundedRectangle(x + 3, y + h / 8, w - 7, h * 3 / 4, w / 3);
            hat(dc, x + w / 6, y, w * 2 / 3, h * 2 / 5);
            draw(dc, :gift, x + w / 4, y + h / 2, w / 2, h * 2 / 5);
        } else if (kind == :cane) {
            fill(dc, SHADE);
            dc.fillRoundedRectangle(x, y, w, h, (w < h ? w : h) / 3);
            fill(dc, WHITE);
            dc.fillRoundedRectangle(x, y, w * 3 / 4 + 1, h * 3 / 4 + 1, (w < h ? w : h) / 3);
            fill(dc, RED);
            if (h >= w) {
                dc.setPenWidth(w / 4 + 1);
                for (var cy = y + w / 2; cy < y + h - w / 2; cy += w * 3 / 4 + 1) {
                    dc.drawLine(x, cy + w / 3, x + w - 1, cy - w / 3);
                }
            } else {
                dc.setPenWidth(h / 3 + 1);
                for (var cx = x + h / 2; cx < x + w - h / 2; cx += h) {
                    dc.drawLine(cx - h / 3, y + h - 1, cx + h / 3, y);
                }
            }
            dc.setPenWidth(1);
        } else if (kind == :star) {
            poly(dc, x, y, w, h, GOLD, [50, 0, 62, 35, 100, 37, 70, 60, 81, 97, 50, 75, 19, 97, 30, 60, 0, 37, 38, 35]);
            poly(dc, x, y, w, h, YELLOW, [50, 16, 58, 41, 80, 43, 62, 56, 68, 78, 50, 65, 32, 78, 38, 56, 20, 43, 42, 41]);
            dot(dc, x, y, w, h, WHITE, 45, 46, 7);
        } else if (kind == :wreath) {
            var cx = x + w / 2;
            var cy = y + h / 2;
            var ring = w * 7 / 16;
            var leaf = w / 16 + 1;
            for (var i = 0; i < 28; i++) {
                var a = i * Math.PI / 14;
                fill(dc, i % 2 == 0 ? DK_GREEN : GREEN);
                var rr = ring + (i % 2 == 0 ? -leaf / 3 : leaf / 3);
                dc.fillCircle(cx + (Math.cos(a) * rr).toNumber(), cy + (Math.sin(a) * rr).toNumber(), leaf);
            }
            for (var i = 0; i < 9; i++) {
                var a = i * 2 * Math.PI / 9;
                fill(dc, i % 3 == 0 ? GOLD : RED);
                dc.fillCircle(cx + (Math.cos(a) * ring).toNumber(), cy + (Math.sin(a) * ring).toNumber(), leaf / 2 + 1);
            }
            bow(dc, cx, cy + ring, w / 6 + 2);
        } else if (kind == :snowball) {
            dot(dc, x, y, w, h, SHADE, 50, 50, 50);
            dot(dc, x, y, w, h, ICE, 46, 46, 43);
            dot(dc, x, y, w, h, WHITE, 40, 40, 30);
            dot(dc, x, y, w, h, ICE, 66, 62, 9);
        } else if (kind == :cap) {
            // The gold cap and loop of a bauble, plus a glint.
            fill(dc, GOLD);
            dc.fillRectangle(x + w * 3 / 8, y - h / 10, w / 4 + 1, h / 5 + 1);
            dc.drawCircle(x + w / 2, y - h / 6, w / 10 + 1);
            dot(dc, x, y, w, h, WHITE, 30, 34, 6);
        } else if (kind == :lights) {
            lights(dc, x, y, w, h);
        }
    }

    function hat(dc as Graphics.Dc, x as Number, y as Number, w as Number, h as Number) as Void {
        poly(dc, x, y, w, h, RED, [14, 80, 32, 24, 58, 0, 80, 14, 94, 50, 74, 40, 84, 80]);
        poly(dc, x, y, w, h, DK_RED, [62, 80, 58, 34, 74, 40, 84, 80]);
        poly(dc, x, y, w, h, WHITE, [6, 72, 92, 72, 92, 100, 6, 100]);
        dot(dc, x, y, w, h, WHITE, 90, 52, 22);
    }

    // A three-tier pine with snow on the boughs, lights and a star.
    function tree(dc as Graphics.Dc, x as Number, y as Number, w as Number, h as Number) as Void {
        poly(dc, x, y, w, h, BROWN, [40, 82, 60, 82, 60, 100, 40, 100]);
        poly(dc, x, y, w, h, DK_GREEN, [50, 40, 100, 88, 0, 88]);
        poly(dc, x, y, w, h, GREEN, [50, 40, 62, 88, 6, 86]);
        poly(dc, x, y, w, h, DK_GREEN, [50, 24, 90, 66, 10, 66]);
        poly(dc, x, y, w, h, GREEN, [50, 24, 58, 66, 16, 64]);
        poly(dc, x, y, w, h, DK_GREEN, [50, 8, 79, 44, 21, 44]);
        poly(dc, x, y, w, h, GREEN, [50, 8, 55, 44, 27, 42]);
        if (w >= 14) {
            fill(dc, WHITE);
            dc.drawLine(x + w * 21 / 100, y + h * 44 / 100, x + w * 36 / 100, y + h * 40 / 100);
            dc.drawLine(x + w * 66 / 100, y + h * 62 / 100, x + w * 88 / 100, y + h * 65 / 100);
            dc.drawLine(x + w * 4 / 100, y + h * 87 / 100, x + w * 26 / 100, y + h * 83 / 100);
        }
        dot(dc, x, y, w, h, RED, 36, 58, 6);
        dot(dc, x, y, w, h, GOLD, 62, 40, 6);
        dot(dc, x, y, w, h, ICE, 68, 79, 6);
        dot(dc, x, y, w, h, GOLD, 30, 80, 6);
        dot(dc, x, y, w, h, RED, 55, 70, 6);
        draw(dc, :star, x + w * 36 / 100, y - h * 4 / 100, w * 28 / 100, h * 24 / 100);
    }

    function bow(dc as Graphics.Dc, cx as Number, cy as Number, s as Number) as Void {
        fill(dc, DK_RED);
        dc.fillPolygon([[cx, cy], [cx - s / 2, cy + s], [cx, cy + s * 2 / 3]] as Array<[Numeric, Numeric]>);
        dc.fillPolygon([[cx, cy], [cx + s / 2, cy + s], [cx, cy + s * 2 / 3]] as Array<[Numeric, Numeric]>);
        fill(dc, RED);
        dc.fillPolygon([[cx, cy], [cx - s, cy - s / 2], [cx - s, cy + s / 2]] as Array<[Numeric, Numeric]>);
        dc.fillPolygon([[cx, cy], [cx + s, cy - s / 2], [cx + s, cy + s / 2]] as Array<[Numeric, Numeric]>);
        fill(dc, GOLD);
        dc.fillCircle(cx, cy, s / 4 + 1);
    }

    // Holly: two pointed leaves and three berries.
    function holly(dc as Graphics.Dc, cx as Number, cy as Number, s as Number) as Void {
        fill(dc, GREEN);
        dc.fillPolygon([[cx, cy], [cx - s, cy - s], [cx - s * 2, cy - s / 4], [cx - s, cy + s / 3]] as Array<[Numeric, Numeric]>);
        fill(dc, DK_GREEN);
        dc.fillPolygon([[cx, cy], [cx + s, cy - s], [cx + s * 2, cy - s / 4], [cx + s, cy + s / 3]] as Array<[Numeric, Numeric]>);
        fill(dc, RED);
        dc.fillCircle(cx - s / 3, cy, s / 3 + 1);
        dc.fillCircle(cx + s / 3, cy, s / 3 + 1);
        dc.fillCircle(cx, cy - s / 2, s / 3 + 1);
    }

    // A fir garland with glowing bulbs around the box (the screen rim if it is round).
    function lights(dc as Graphics.Dc, x as Number, y as Number, w as Number, h as Number) as Void {
        var colors = [RED, GOLD, GREEN, 0x00AAFF] as Array<Number>;
        var halos = [0x550000, 0x555500, 0x005500, 0x000055] as Array<Number>;
        var round = w == dc.getWidth() && System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_ROUND;
        var br = dc.getWidth() / 110 + 1;
        var inset = br * 2;
        var n = 20;
        fill(dc, DK_GREEN);
        dc.setPenWidth(br + 1);
        if (round) {
            dc.drawCircle(x + w / 2, y + h / 2, w / 2 - inset);
        } else {
            dc.drawRectangle(x + inset, y + inset, w - inset * 2, h - inset * 2);
        }
        dc.setPenWidth(1);
        for (var i = 0; i < n * 2; i++) {
            var px;
            var py;
            if (round) {
                var a = i * Math.PI / n;
                px = x + w / 2 + (Math.cos(a) * (w / 2 - inset)).toNumber();
                py = y + h / 2 + (Math.sin(a) * (h / 2 - inset)).toNumber();
            } else {
                var side = i / 10;
                var t = i % 10;
                px = side == 0 ? x + inset + (w - inset * 2) * t / 10 : (side == 1 ? x + w - inset : (side == 2 ? x + w - inset - (w - inset * 2) * t / 10 : x + inset));
                py = side == 0 ? y + inset : (side == 1 ? y + inset + (h - inset * 2) * t / 10 : (side == 2 ? y + h - inset : y + h - inset - (h - inset * 2) * t / 10));
            }
            if (i % 2 == 1) {
                // Needles between the bulbs.
                fill(dc, GREEN);
                dc.drawLine(px - br * 2, py - br, px + br * 2, py + br);
                dc.drawLine(px - br * 2, py + br, px + br * 2, py - br);
                continue;
            }
            var c = (i / 2) % 4;
            fill(dc, halos[c]);
            dc.fillCircle(px, py, br * 2);
            fill(dc, colors[c]);
            dc.fillCircle(px, py, br + 1);
            fill(dc, WHITE);
            dc.fillCircle(px - br / 2, py - br / 2, br / 3 + 1);
        }
    }

    // Snowy night: flakes, the Christmas star, snow hills with pines, holly and the garland.
    function scene(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        for (var i = 1; i <= 48; i++) {
            var x = (i * 89 + i * i * 7) % w;
            var y = (i * 53 + i * i * 17) % h;
            fill(dc, i % 3 == 0 ? SHADE : ICE);
            if (i % 8 == 0) {
                var s = w / 90 + 2;
                dc.drawLine(x - s, y, x + s + 1, y);
                dc.drawLine(x - s / 2, y - s, x + s / 2 + 1, y + s);
                dc.drawLine(x - s / 2, y + s, x + s / 2 + 1, y - s);
            } else {
                dc.fillCircle(x, y, i % 4 == 0 ? 2 : 1);
            }
        }
        draw(dc, :star, w * 14 / 100, h * 17 / 100, w / 14, h / 14);
        fill(dc, SHADE);
        dc.fillEllipse(w / 4, h + h / 40, w * 2 / 5, h / 9);
        dc.fillEllipse(w * 4 / 5, h + h / 30, w * 2 / 5, h / 9);
        tree(dc, w * 5 / 100, h * 66 / 100, w / 9, h * 15 / 100);
        tree(dc, w * 84 / 100, h * 68 / 100, w / 10, h * 13 / 100);
        fill(dc, ICE);
        dc.fillEllipse(w / 3, h + h / 30, w / 3, h / 13);
        fill(dc, WHITE);
        dc.fillEllipse(w * 2 / 3, h + h / 24, w / 3, h / 13);
        lights(dc, 0, 0, w, h);
        holly(dc, w * 79 / 100, h * 14 / 100, w / 40 + 2);
    }
}
