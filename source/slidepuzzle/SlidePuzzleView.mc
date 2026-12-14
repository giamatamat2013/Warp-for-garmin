import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Timer;

(:mediumGames :extendedCode)
class SlidePuzzleView extends WatchUi.View {

    private const BLANK = 0;
    private const SHUFFLE_MOVES = 150;

    private var _width as Number = 0;
    private var _height as Number = 0;
    private var _boardLeft as Number = 0;
    private var _boardTop as Number = 0;
    private var _cellSize as Number = 0;

    private var _n as Number = 4;
    private var _cells as Array<Number>;
    private var _moves as Number = 0;
    private var _solved as Boolean = false;
    private var _cursor as Number = 0;
    private var _slideTo as Number = -1; // cell the sliding tile is heading to
    private var _slideFrom as Number = 0;
    private var _slideStep as Number = 0; // frames left in the slide
    private var _timer as Timer.Timer = new Timer.Timer();

    function initialize() {
        View.initialize();
        _cells = [];
        shuffle();
    }

    function onLayout(dc as Dc) as Void {
        _width = dc.getWidth();
        _height = dc.getHeight();
        layoutBoard();
    }

    function onHide() as Void {
        endSlide();
    }

    private function layoutBoard() as Void {
        // Leaves room for the frame and the two text lines.
        var boardSize = BoardMetrics.squareBoardSize(_width, _height, 16) * 15 / 16;
        _cellSize = boardSize / _n;
        boardSize = _cellSize * _n;
        _boardLeft = (_width - boardSize) / 2;
        _boardTop = (_height - boardSize) / 2;
    }

    function setBoardSize(n as Number) as Void {
        _n = n;
        _cursor = 0;
        if (_width > 0) {
            layoutBoard();
        }
        shuffle();
    }

    private function shuffle() as Void {
        endSlide();
        var total = _n * _n;
        _cells = new Array<Number>[total];
        var i = 0;
        while (i < total - 1) {
            _cells[i] = i + 1;
            i++;
        }
        _cells[total - 1] = BLANK;

        var blankIdx = total - 1;
        var moveCount = 0;
        while (moveCount < SHUFFLE_MOVES) {
            var neighbors = neighborIndices(blankIdx);
            var pick = neighbors[(Math.rand() % neighbors.size()).abs()];
            _cells[blankIdx] = _cells[pick];
            _cells[pick] = BLANK;
            blankIdx = pick;
            moveCount++;
        }

        _moves = 0;
        _solved = false;
        WatchUi.requestUpdate();
    }

    private function neighborIndices(idx as Number) as Array<Number> {
        var row = idx / _n;
        var col = idx % _n;
        var result = [] as Array<Number>;
        if (row > 0) { result.add(idx - _n); }
        if (row < _n - 1) { result.add(idx + _n); }
        if (col > 0) { result.add(idx - 1); }
        if (col < _n - 1) { result.add(idx + 1); }
        return result;
    }

    private function blankIndex() as Number {
        var i = 0;
        while (i < _cells.size()) {
            if (_cells[i] == BLANK) {
                return i;
            }
            i++;
        }
        return -1;
    }

    private function checkSolved() as Boolean {
        var i = 0;
        while (i < _cells.size() - 1) {
            if (_cells[i] != i + 1) {
                return false;
            }
            i++;
        }
        return _cells[_cells.size() - 1] == BLANK;
    }

    function handleTap(x as Number, y as Number) as Void {
        if (_solved) {
            shuffle();
            return;
        }
        if (x < _boardLeft || y < _boardTop) {
            return;
        }
        var col = (x - _boardLeft) / _cellSize;
        var row = (y - _boardTop) / _cellSize;
        if (col < 0 || col >= _n || row < 0 || row >= _n) {
            return;
        }
        _cursor = row * _n + col;
        slideAt(_cursor);
    }

    // Buttons: UP/DOWN step through the tiles in order (reaches every tile even
    // with only two keys), LEFT/RIGHT move one column, ENTER slides the tile
    // under the cursor into the gap if it is next to it.
    function stepCursor(delta as Number) as Void {
        var idx = _cursor + delta;
        if (idx < 0) {
            idx = 0;
        } else if (idx >= _n * _n) {
            idx = _n * _n - 1;
        }
        _cursor = idx;
        WatchUi.requestUpdate();
    }

    function moveColumn(delta as Number) as Void {
        var col = _cursor % _n + delta;
        if (col >= 0 && col < _n) {
            _cursor = (_cursor / _n) * _n + col;
            WatchUi.requestUpdate();
        }
    }

    function pressCursor() as Void {
        if (_solved) {
            shuffle();
            return;
        }
        slideAt(_cursor);
    }

    private function slideAt(idx as Number) as Void {
        if (_cells[idx] == BLANK) {
            return;
        }

        var blankIdx = blankIndex();
        var neighbors = neighborIndices(blankIdx);
        var adjacent = false;
        var i = 0;
        while (i < neighbors.size()) {
            if (neighbors[i] == idx) {
                adjacent = true;
            }
            i++;
        }
        if (!adjacent) {
            return;
        }

        _cells[blankIdx] = _cells[idx];
        _cells[idx] = BLANK;
        _moves++;
        endSlide();
        _slideFrom = idx;
        _slideTo = blankIdx;
        _slideStep = 3;
        _timer.start(method(:onSlideTick), 50, true);

        if (checkSolved()) {
            _solved = true;
            HighScores.submitFastest("slidepuzzle_best" + _n, _moves);
        }
        WatchUi.requestUpdate();
    }

    function onSlideTick() as Void {
        _slideStep--;
        if (_slideStep <= 0) {
            endSlide();
        }
        WatchUi.requestUpdate();
    }

    private function endSlide() as Void {
        _timer.stop();
        _slideStep = 0;
        _slideTo = -1;
    }

    // A raised wooden tile, green once it sits in its final place.
    private function drawTile(dc as Dc, x as Number, y as Number, value as Number, placed as Boolean) as Void {
        var size = _cellSize - 2;
        var r = size / 6;
        var lift = size / 14 + 1;
        dc.setColor(placed ? 0x005500 : Xmas.color(0xAA5500, 0x550000), Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x + 1, y + 1, size, size, r);
        dc.setColor(placed ? 0xAAFFAA : Xmas.color(0xFFFFAA, 0xFFFFFF), Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x + 1, y + 1, size - lift, size - lift, r);
        dc.setColor(placed ? 0x00AA55 : Xmas.color(0xFFAA55, 0xAA0000), Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x + 1 + lift / 2, y + 1 + lift / 2, size - lift * 3 / 2, size - lift * 3 / 2, r);
        var font = _cellSize >= 60 ? Graphics.FONT_MEDIUM : (_cellSize >= 36 ? Graphics.FONT_SMALL : Graphics.FONT_XTINY);
        dc.setColor(placed ? 0xFFFFFF : Xmas.color(0x550000, 0xFFFFFF), Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + _cellSize / 2 - lift / 2, y + _cellSize / 2 - lift / 2, font, value.toString(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function onUpdate(dc as Dc) as Void {
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        Xmas.scene(dc);

        var board = _cellSize * _n;
        var rim = board / 40 + 2;
        dc.setColor(0xFFAA00, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(_boardLeft - rim - 2, _boardTop - rim - 2, board + rim * 2 + 4, board + rim * 2 + 4, rim * 2 + 2);
        dc.setColor(0x552200, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(_boardLeft - rim, _boardTop - rim, board + rim * 2, board + rim * 2, rim * 2);
        dc.setColor(0x000000, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(_boardLeft, _boardTop, board, board, rim);

        for (var idx = 0; idx < _n * _n; idx++) {
            var value = _cells[idx];
            if (value == BLANK) {
                continue;
            }
            var x = _boardLeft + (idx % _n) * _cellSize;
            var y = _boardTop + (idx / _n) * _cellSize;
            if (idx == _slideTo) {
                x += (_slideFrom % _n - idx % _n) * _cellSize * _slideStep / 4;
                y += (_slideFrom / _n - idx / _n) * _cellSize * _slideStep / 4;
            }
            drawTile(dc, x, y, value, value == idx + 1);
        }

        // Button cursor: a frame around the selected cell.
        dc.setColor(0x00FFFF, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawRoundedRectangle(_boardLeft + (_cursor % _n) * _cellSize, _boardTop + (_cursor / _n) * _cellSize,
            _cellSize, _cellSize, _cellSize / 6);
        dc.setPenWidth(1);

        var best = HighScores.get("slidepuzzle_best" + _n);
        var edge = _boardTop - rim - 2;
        var middle = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_width / 2, edge / 2, Graphics.FONT_XTINY, "Moves " + _moves, middle);
        var footer = (_solved ? _moves + " moves" : (best > 0 ? "Best " + best : (_n * _n - 1) + " Puzzle")).toString();
        Xmas.backing(dc, _width / 2, _height - edge / 2, Graphics.FONT_XTINY, footer);
        dc.setColor(0xFFAA00, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_width / 2, _height - edge / 2, Graphics.FONT_XTINY,
            footer, middle);

        if (_solved) {
            Card.draw(dc, "Solved!", Card.WIN, _moves + " moves", null);
        }
    }

}
