import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Lang;
import Toybox.Math;

// Lights Out: press a light to flip it and the lights above, below, and beside it.
// Turn every light off to clear the board. Fewer moves is better.
(:extraGames :extendedCode)
class LightsOutView extends WatchUi.View {

    private const HIGH_SCORE_KEY = "lightsout_best";
    private const SIZE = 5;
    private const SCRAMBLE_PRESSES = 14;

    private var _width as Number = 0;
    private var _height as Number = 0;
    private var _boardLeft as Number = 0;
    private var _boardTop as Number = 0;
    private var _cell as Number = 1;

    private var _lit as Array<Boolean>;
    private var _cursor as Number = 0;
    private var _moves as Number = 0;
    private var _won as Boolean = false;
    private var _best as Number?;

    function initialize() {
        View.initialize();
        _lit = [];
        _best = HighScores.getRaw(HIGH_SCORE_KEY);
        newPuzzle();
    }

    function onLayout(dc as Dc) as Void {
        _width = dc.getWidth();
        _height = dc.getHeight();
        _cell = BoardMetrics.squareBoardSize(_width, _height, 16) / SIZE;
        _boardLeft = (_width - _cell * SIZE) / 2;
        _boardTop = (_height - _cell * SIZE) / 2;
    }

    // Starts from all lights off and presses random lights, so every board can be solved.
    function newPuzzle() as Void {
        _lit = [];
        for (var i = 0; i < SIZE * SIZE; i++) {
            _lit.add(false);
        }
        var presses = 0;
        while (presses < SCRAMBLE_PRESSES || !anyLit()) {
            flipAt((Math.rand() % (SIZE * SIZE)).abs());
            presses++;
        }
        _cursor = 0;
        _moves = 0;
        _won = false;
        WatchUi.requestUpdate();
    }

    private function toggle(row as Number, col as Number) as Void {
        var i = row * SIZE + col;
        _lit[i] = !_lit[i];
    }

    private function flipAt(idx as Number) as Void {
        var row = idx / SIZE;
        var col = idx % SIZE;
        toggle(row, col);
        if (row > 0) {
            toggle(row - 1, col);
        }
        if (row < SIZE - 1) {
            toggle(row + 1, col);
        }
        if (col > 0) {
            toggle(row, col - 1);
        }
        if (col < SIZE - 1) {
            toggle(row, col + 1);
        }
    }

    private function anyLit() as Boolean {
        for (var i = 0; i < _lit.size(); i++) {
            if (_lit[i]) {
                return true;
            }
        }
        return false;
    }

    // Presses the light at idx (a tap, or ENTER at the cursor). After a win, any press
    // starts a new board.
    function press(idx as Number) as Void {
        if (_won) {
            newPuzzle();
            return;
        }
        if (idx < 0 || idx >= SIZE * SIZE) {
            return;
        }
        _cursor = idx;
        flipAt(idx);
        _moves += 1;
        if (!anyLit()) {
            _won = true;
            HighScores.submitFastest(HIGH_SCORE_KEY, _moves);
            _best = HighScores.getRaw(HIGH_SCORE_KEY);
        }
        WatchUi.requestUpdate();
    }

    function tapAt(x as Number, y as Number) as Void {
        if (_won) {
            newPuzzle();
            return;
        }
        if (x < _boardLeft || y < _boardTop) {
            return;
        }
        var col = (x - _boardLeft) / _cell;
        var row = (y - _boardTop) / _cell;
        if (col >= SIZE || row >= SIZE) {
            return;
        }
        press(row * SIZE + col);
    }

    // Button press: step the cursor through the lights, wrapping at the ends.
    function stepCursor(delta as Number) as Void {
        _cursor = (_cursor + delta + SIZE * SIZE) % (SIZE * SIZE);
        WatchUi.requestUpdate();
    }

    function pressCursor() as Void {
        press(_cursor);
    }

    (:richGfx)
    function onUpdate(dc as Dc) as Void {
        Gfx.bg(dc, Graphics.COLOR_BLACK, 0x000055);
        Gfx.tile(dc, _boardLeft - 3, _boardTop - 3, _cell * SIZE + 6, _cell * SIZE + 6, 0x000000, 0x555555, 0x000000);

        var best = (_best == null) ? "-" : (_best as Number).toString();
        Gfx.plate(dc, _width / 2, _boardTop / 2, Graphics.FONT_XTINY, "Moves " + _moves.toString() + "  Best " + best, Graphics.COLOR_WHITE);

        var pad = _cell / 12 + 1;
        var side = _cell - pad * 2;
        for (var row = 0; row < SIZE; row++) {
            for (var col = 0; col < SIZE; col++) {
                var idx = row * SIZE + col;
                var x = _boardLeft + col * _cell + pad;
                var y = _boardTop + row * _cell + pad;
                if (_lit[idx]) {
                    Gfx.tile(dc, x, y, side, side, Xmas.color(0xFFAA00, 0xAA0000), Xmas.color(0xFFFF55, 0xFF5555), Xmas.color(0xAA5500, 0x550000));
                    dc.setColor(0xFFFFAA, Graphics.COLOR_TRANSPARENT);
                    dc.fillCircle(x + side / 2, y + side / 2, side / 4);
                    Xmas.draw(dc, :star, x + side / 8, y + side / 8, side * 3 / 4, side * 3 / 4);
                } else {
                    Gfx.tile(dc, x, y, side, side, 0x555555, 0xAAAAAA, 0x000000);
                }
                if (idx == _cursor && !_won) {
                    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
                    dc.setPenWidth(3);
                    dc.drawRoundedRectangle(x - 2, y - 2, side + 4, side + 4, 7);
                    dc.setPenWidth(1);
                }
            }
        }

        if (_won) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.fillRoundedRectangle(_width / 6, _height / 3, _width * 2 / 3, _height / 3, 10);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            TextStack.draw(dc, _width / 2, _height / 2,
                ["Solved in " + _moves.toString() + " moves", "Tap for a new board"],
                [Graphics.FONT_SMALL, Graphics.FONT_TINY], 6);
        }
    }

    // Original flat drawing for the low-memory watches.
    (:plainGfx)
    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var best = (_best == null) ? "-" : (_best as Number).toString();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_width / 2, _height / 16, Graphics.FONT_XTINY, "Moves " + _moves.toString() + "  Best " + best, Graphics.TEXT_JUSTIFY_CENTER);

        var pad = _cell / 12 + 1;
        var side = _cell - pad * 2;
        for (var row = 0; row < SIZE; row++) {
            for (var col = 0; col < SIZE; col++) {
                var idx = row * SIZE + col;
                var x = _boardLeft + col * _cell + pad;
                var y = _boardTop + row * _cell + pad;
                if (_lit[idx]) {
                    dc.setColor(Graphics.COLOR_YELLOW, Graphics.COLOR_TRANSPARENT);
                } else {
                    dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
                }
                dc.fillRoundedRectangle(x, y, side, side, 6);
                if (_lit[idx]) {
                    // A bright core makes a lit light look switched on.
                    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
                    dc.fillRoundedRectangle(x + side / 4, y + side / 4, side / 2, side / 2, 4);
                }
                if (idx == _cursor && !_won) {
                    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
                    dc.setPenWidth(3);
                    dc.drawRoundedRectangle(x - 2, y - 2, side + 4, side + 4, 7);
                    dc.setPenWidth(1);
                }
            }
        }

        if (_won) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.fillRoundedRectangle(_width / 6, _height / 3, _width * 2 / 3, _height / 3, 10);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            TextStack.draw(dc, _width / 2, _height / 2,
                ["Solved in " + _moves.toString() + " moves", "Tap for a new board"],
                [Graphics.FONT_SMALL, Graphics.FONT_TINY], 6);
        }
    }

}
