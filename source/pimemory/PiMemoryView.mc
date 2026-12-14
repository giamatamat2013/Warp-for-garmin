import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Lang;
import Toybox.System;

// Type the digits of pi from memory. A wrong digit ends the round; the score is
// the number of digits typed correctly.
(:extendedCode)
class PiMemoryView extends WatchUi.View {

    private const HIGH_SCORE_KEY = "pimemory_high";

    private var _width as Number = 0;
    private var _height as Number = 0;
    private var _left as Number = 0;
    private var _top as Number = 0;
    private var _cellW as Number = 0;
    private var _cellH as Number = 0;

    private var _count as Number = 0;       // digits typed correctly
    private var _over as Boolean = false;
    private var _cursor as Number = 0;      // 0..8 = digits 1..9, 9 = digit 0
    private var _highScore as Number = 0;
    private var _digits as String = "";

    function initialize() {
        View.initialize();
        _highScore = HighScores.get(HIGH_SCORE_KEY);
        // Digits live in a JSON resource (not in code) and are cut to what free RAM allows.
        var all = loadDigits();
        var cap = System.getSystemStats().freeMemory / 8;
        _digits = (cap < all.length()) ? all.substring(0, cap < 50 ? 50 : cap) : all;
    }

    (:modernApi)
    private function loadDigits() as String {
        return (WatchUi.loadResource(Rez.JsonData.pi_digits) as Dictionary)["d"] as String;
    }

    // Watches below API 3.0 have no JSON resources: a short built-in string.
    (:legacyApi)
    private function loadDigits() as String {
        return "1415926535897932384626433832795028841971693993751058209749445923078164062862089986280348253421170679";
    }

    function onLayout(dc as Dc) as Void {
        _width = dc.getWidth();
        _height = dc.getHeight();
        var size = BoardMetrics.squareBoardSize(_width, _height, 16);
        _left = (_width - size) / 2;
        _top = (_height - size) / 2;
        _cellW = size / 3;
        _cellH = size / 5;
    }

    // Keypad cell of key k: 1-9 in a 3x3 block, 0 under the 8.
    private function keyX(k as Number) as Number {
        return _left + (k == 9 ? 1 : k % 3) * _cellW;
    }

    private function keyY(k as Number) as Number {
        return _top + _cellH + (k == 9 ? 3 : k / 3) * _cellH;
    }

    private function digitOf(k as Number) as Number {
        return (k + 1) % 10;
    }

    function handleTap(x as Number, y as Number) as Void {
        if (_over) {
            restart();
            return;
        }
        var k = 0;
        while (k < 10) {
            if (x >= keyX(k) && x < keyX(k) + _cellW && y >= keyY(k) && y < keyY(k) + _cellH) {
                _cursor = k;
                pressCursor();
                return;
            }
            k++;
        }
    }

    function stepCursor(delta as Number) as Void {
        _cursor = (_cursor + delta + 10) % 10;
        WatchUi.requestUpdate();
    }

    function pressCursor() as Void {
        if (_over) {
            restart();
            return;
        }
        if (digitOf(_cursor) == _digits.substring(_count, _count + 1).toNumber()) {
            _count += 1;
            if (_count >= _digits.length()) {
                finish();
            }
        } else {
            finish();
        }
        WatchUi.requestUpdate();
    }

    private function finish() as Void {
        _over = true;
        HighScores.submit(HIGH_SCORE_KEY, _count);
        _highScore = HighScores.get(HIGH_SCORE_KEY);
    }

    private function restart() as Void {
        _count = 0;
        _over = false;
        WatchUi.requestUpdate();
    }

    (:richGfx)
    function onUpdate(dc as Dc) as Void {
        Gfx.bg(dc, Graphics.COLOR_BLACK, 0x000055);
        var mid = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        Gfx.plate(dc, _width / 2, _top / 2, Graphics.FONT_XTINY, "Score: " + _count + "  Best:" + _highScore, Graphics.COLOR_WHITE);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);

        // Typed digits (last 9), or the missed digit after a mistake.
        var shown = "3." + _digits.substring(0, _count);
        if (shown.length() > 9) {
            shown = ".." + shown.substring(shown.length() - 7, shown.length());
        }
        if (_over && _count < _digits.length()) {
            dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
            shown = "Next: " + _digits.substring(_count, _count + 1);
        } else if (_over) {
            dc.setColor(Graphics.COLOR_GREEN, Graphics.COLOR_TRANSPARENT);
            shown = "Perfect!";
        }
        dc.drawText(_width / 2, _top + _cellH / 2, Graphics.FONT_SMALL, shown, mid);

        var k = 0;
        while (k < 10) {
            var x = keyX(k);
            var y = keyY(k);
            Gfx.tile(dc, x + 2, y + 2, _cellW - 4, _cellH - 4, Xmas.color(0x555555, k % 2 == 0 ? 0xAA0000 : 0x005500), Xmas.color(0xAAAAAA, 0xFFAA00), 0x000000);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x + _cellW / 2, y + _cellH / 2, Graphics.FONT_SMALL, digitOf(k).toString(), mid);
            k++;
        }

        // Button cursor.
        dc.setColor(Graphics.COLOR_YELLOW, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(keyX(_cursor) + 1, keyY(_cursor) + 1, _cellW - 2, _cellH - 2, 6);

        if (_over) {
            var perfect = _count >= _digits.length();
            Card.score(dc, perfect ? "Perfect!" : "Game Over", perfect ? Card.WIN : Card.LOSE, _count, _highScore);
        }
    }

    // Original flat drawing for the low-memory watches.
    (:plainGfx)
    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        var mid = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_width / 2, 2, Graphics.FONT_XTINY, "Score: " + _count + "  Best:" + _highScore, Graphics.TEXT_JUSTIFY_CENTER);

        // Typed digits (last 9), or the missed digit after a mistake.
        var shown = "3." + _digits.substring(0, _count);
        if (shown.length() > 9) {
            shown = ".." + shown.substring(shown.length() - 7, shown.length());
        }
        if (_over && _count < _digits.length()) {
            dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
            shown = "Next: " + _digits.substring(_count, _count + 1);
        } else if (_over) {
            dc.setColor(Graphics.COLOR_GREEN, Graphics.COLOR_TRANSPARENT);
            shown = "Perfect!";
        }
        dc.drawText(_width / 2, _top + _cellH / 2, Graphics.FONT_SMALL, shown, mid);

        var k = 0;
        while (k < 10) {
            var x = keyX(k);
            var y = keyY(k);
            dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(x + 2, y + 2, _cellW - 4, _cellH - 4, 6);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x + _cellW / 2, y + _cellH / 2, Graphics.FONT_SMALL, digitOf(k).toString(), mid);
            k++;
        }

        // Button cursor.
        dc.setColor(Graphics.COLOR_YELLOW, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(keyX(_cursor) + 1, keyY(_cursor) + 1, _cellW - 2, _cellH - 2, 6);

        if (_over) {
            var perfect = _count >= _digits.length();
            Card.score(dc, perfect ? "Perfect!" : "Game Over", perfect ? Card.WIN : Card.LOSE, _count, _highScore);
        }
    }

}
