import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

(:bigGames :extendedCode)
class MinesweeperView extends WatchUi.View {

    private const HIGH_SCORE_KEY = "minesweeper_best";
    private const MINE_DENSITY_PCT = 15;

    private var _gridSize as Number = 8;

    private var _width as Number = 0;
    private var _height as Number = 0;
    private var _boardLeft as Number = 0;
    private var _boardTop as Number = 0;
    private var _cellSize as Number = 0;

    private var _mines as Array<Boolean>;
    private var _revealed as Array<Boolean>;
    private var _flags as Array<Boolean>;
    private var _counts as Array<Number>;
    private var _minesPlaced as Boolean = false;
    private var _mineCount as Number = 0;
    private var _cursor as Number = 0;

    private var _gameOver as Boolean = false;
    private var _won as Boolean = false;
    private var _startTimeMs as Number = 0;
    private var _elapsedMs as Number = 0;
    private var _bestMs as Number?;

    function initialize() {
        View.initialize();
        _mines = [];
        _revealed = [];
        _flags = [];
        _counts = [];
        _bestMs = HighScores.getRaw(HIGH_SCORE_KEY);
        resetCells();
    }

    private function resetCells() as Void {
        var total = _gridSize * _gridSize;
        _mines = [] as Array<Boolean>;
        _revealed = [] as Array<Boolean>;
        _flags = [] as Array<Boolean>;
        _counts = [] as Array<Number>;
        var i = 0;
        while (i < total) {
            _mines.add(false);
            _revealed.add(false);
            _flags.add(false);
            _counts.add(0);
            i++;
        }
        _minesPlaced = false;
        _mineCount = 0;
        _gameOver = false;
        _won = false;
        _startTimeMs = System.getTimer();
    }

    function onLayout(dc as Dc) as Void {
        _width = dc.getWidth();
        _height = dc.getHeight();
        layoutBoard();
    }

    private function layoutBoard() as Void {
        var boardSize = BoardMetrics.squareBoardSize(_width, _height, 16);
        _cellSize = boardSize / _gridSize;
        boardSize = _cellSize * _gridSize;
        _boardLeft = (_width - boardSize) / 2;
        _boardTop = (_height - boardSize) / 2;
    }

    function setBoardSize(gridSize as Number) as Void {
        _gridSize = gridSize;
        if (_width > 0) {
            layoutBoard();
        }
        resetGame();
    }

    function resetGame() as Void {
        resetCells();
        WatchUi.requestUpdate();
    }

    // Index of the cell under screen point (x, y), or -1 outside the board.
    private function cellAt(x as Number, y as Number) as Number {
        if (x < _boardLeft || y < _boardTop) {
            return -1;
        }
        var col = (x - _boardLeft) / _cellSize;
        var row = (y - _boardTop) / _cellSize;
        if (col < 0 || col >= _gridSize || row < 0 || row >= _gridSize) {
            return -1;
        }
        return row * _gridSize + col;
    }

    // Hold: place or remove a flag on a hidden cell. Flagged cells ignore taps,
    // so a flag can't be opened by accident.
    function toggleFlag(x as Number, y as Number) as Void {
        if (_gameOver) {
            return;
        }
        var idx = cellAt(x, y);
        if (idx < 0) {
            return;
        }
        _cursor = idx;
        flagCell(idx);
    }

    function handleTap(x as Number, y as Number) as Void {
        if (_gameOver) {
            resetGame();
            return;
        }
        var idx = cellAt(x, y);
        if (idx < 0) {
            return;
        }
        _cursor = idx;
        openCell(idx);
    }

    // Buttons: UP/DOWN step through the cells in order (reaches every cell even
    // with only two keys), LEFT/RIGHT move one column.
    function stepCursor(delta as Number) as Void {
        var last = _gridSize * _gridSize - 1;
        var idx = _cursor + delta;
        if (idx < 0) {
            idx = 0;
        } else if (idx > last) {
            idx = last;
        }
        _cursor = idx;
        WatchUi.requestUpdate();
    }

    function moveColumn(delta as Number) as Void {
        var col = _cursor % _gridSize + delta;
        if (col >= 0 && col < _gridSize) {
            _cursor = (_cursor / _gridSize) * _gridSize + col;
            WatchUi.requestUpdate();
        }
    }

    // Buttons: a quick ENTER opens the cell under the cursor; a held ENTER flags it.
    function pressCursor() as Void {
        if (_gameOver) {
            resetGame();
            return;
        }
        openCell(_cursor);
    }

    function flagCursor() as Void {
        if (!_gameOver) {
            flagCell(_cursor);
        }
    }

    private function flagCell(idx as Number) as Void {
        if (_revealed[idx]) {
            return;
        }
        _flags[idx] = !_flags[idx];
        WatchUi.requestUpdate();
    }

    private function openCell(idx as Number) as Void {
        if (_revealed[idx] || _flags[idx]) {
            return;
        }

        if (!_minesPlaced) {
            placeMines(idx);
            computeCounts();
            _minesPlaced = true;
            _startTimeMs = System.getTimer();
        }

        if (_mines[idx]) {
            _revealed[idx] = true;
            revealAllMines();
            _gameOver = true;
            _won = false;
            WatchUi.requestUpdate();
            return;
        }

        floodReveal(idx);

        if (checkWin()) {
            _gameOver = true;
            _won = true;
            _elapsedMs = System.getTimer() - _startTimeMs;
            HighScores.submitFastest(HIGH_SCORE_KEY, _elapsedMs);
            _bestMs = HighScores.getRaw(HIGH_SCORE_KEY);
        }
        WatchUi.requestUpdate();
    }

    // Mines are placed only after the first tap, excluding that cell and its
    // immediate neighbors, so the first reveal is always safe.
    private function placeMines(safeIdx as Number) as Void {
        var n = _gridSize;
        var total = n * n;
        var safeRow = safeIdx / n;
        var safeCol = safeIdx % n;
        var excluded = [] as Array<Boolean>;
        var i = 0;
        while (i < total) {
            excluded.add(false);
            i++;
        }
        var dr = -1;
        while (dr <= 1) {
            var dc2 = -1;
            while (dc2 <= 1) {
                var r = safeRow + dr;
                var c = safeCol + dc2;
                if (r >= 0 && r < n && c >= 0 && c < n) {
                    excluded[r * n + c] = true;
                }
                dc2++;
            }
            dr++;
        }

        _mineCount = total * MINE_DENSITY_PCT / 100;
        if (_mineCount < 1) {
            _mineCount = 1;
        }

        var placed = 0;
        var guard = 0;
        while (placed < _mineCount && guard < total * 50) {
            var idx = (Math.rand() % total).abs();
            guard++;
            if (excluded[idx] || _mines[idx]) {
                continue;
            }
            _mines[idx] = true;
            placed++;
        }
    }

    private function computeCounts() as Void {
        var n = _gridSize;
        var r = 0;
        while (r < n) {
            var c = 0;
            while (c < n) {
                if (!_mines[r * n + c]) {
                    _counts[r * n + c] = countNeighborMines(r, c);
                }
                c++;
            }
            r++;
        }
    }

    private function countNeighborMines(row as Number, col as Number) as Number {
        var n = _gridSize;
        var count = 0;
        var dr = -1;
        while (dr <= 1) {
            var dc2 = -1;
            while (dc2 <= 1) {
                if (!(dr == 0 && dc2 == 0)) {
                    var r = row + dr;
                    var c = col + dc2;
                    if (r >= 0 && r < n && c >= 0 && c < n && _mines[r * n + c]) {
                        count++;
                    }
                }
                dc2++;
            }
            dr++;
        }
        return count;
    }

    // Explicit stack-based flood fill (no recursion) so revealing a large
    // open area can't grow the call stack on embedded hardware.
    private function floodReveal(startIdx as Number) as Void {
        var n = _gridSize;
        var stack = [] as Array<Number>;
        stack.add(startIdx);
        while (stack.size() > 0) {
            var idx = stack[stack.size() - 1];
            stack = stack.slice(0, stack.size() - 1) as Array<Number>;
            if (_revealed[idx] || _mines[idx]) {
                continue;
            }
            _revealed[idx] = true;
            if (_counts[idx] == 0) {
                var row = idx / n;
                var col = idx % n;
                var dr = -1;
                while (dr <= 1) {
                    var dc2 = -1;
                    while (dc2 <= 1) {
                        if (!(dr == 0 && dc2 == 0)) {
                            var r = row + dr;
                            var c = col + dc2;
                            if (r >= 0 && r < n && c >= 0 && c < n) {
                                var nIdx = r * n + c;
                                if (!_revealed[nIdx] && !_mines[nIdx]) {
                                    stack.add(nIdx);
                                }
                            }
                        }
                        dc2++;
                    }
                    dr++;
                }
            }
        }
    }

    private function revealAllMines() as Void {
        var i = 0;
        while (i < _mines.size()) {
            if (_mines[i]) {
                _revealed[i] = true;
            }
            i++;
        }
    }

    private function checkWin() as Boolean {
        var total = _gridSize * _gridSize;
        var i = 0;
        while (i < total) {
            if (!_mines[i] && !_revealed[i]) {
                return false;
            }
            i++;
        }
        return true;
    }

    function onUpdate(dc as Dc) as Void {
        Gfx.bg(dc, Graphics.COLOR_BLACK, 0x000055);

        var label = "Hold a cell to flag";
        if (_gameOver) {
            if (_won) {
                label = "Cleared! Time: " + (_elapsedMs / 1000).toString() + "s";
            } else {
                label = "Boom! Game Over";
            }
        }
        Gfx.plate(dc, _width / 2, _boardTop / 2, Graphics.FONT_XTINY, label, Graphics.COLOR_WHITE);

        var n = _gridSize;
        var r = 0;
        while (r < n) {
            var c = 0;
            while (c < n) {
                drawCell(dc, r, c);
                c++;
            }
            r++;
        }

        // Button cursor: a yellow frame around the selected cell.
        dc.setColor(Graphics.COLOR_YELLOW, Graphics.COLOR_TRANSPARENT);
        dc.drawRectangle(_boardLeft + (_cursor % n) * _cellSize + 1, _boardTop + (_cursor / n) * _cellSize + 1, _cellSize - 2, _cellSize - 2);
    }

    // A red pennant on a pole, with a base, drawn inside the cell at (x, y).
    private function drawFlag(dc as Dc, x as Number, y as Number) as Void {
        var s = _cellSize;
        if (Xmas.draw(dc, :tree, x + s / 8, y + s / 8, s * 3 / 4, s * 3 / 4)) {
            return;
        }
        var poleX = x + s * 38 / 100;
        var poleTop = y + s * 18 / 100;
        var poleBottom = y + s * 80 / 100;
        dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[poleX, poleTop], [x + s * 78 / 100, y + s * 36 / 100], [poleX, y + s * 54 / 100]]);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(poleX - 1, poleTop, 2, poleBottom - poleTop);
        dc.fillRectangle(x + s * 25 / 100, poleBottom, s * 50 / 100, 2);
    }

    private function drawCell(dc as Dc, row as Number, col as Number) as Void {
        var idx = row * _gridSize + col;
        var x = _boardLeft + col * _cellSize;
        var y = _boardTop + row * _cellSize;

        if (!_revealed[idx]) {
            Gfx.tile(dc, x + 1, y + 1, _cellSize - 1, _cellSize - 1, Xmas.color(0x5555AA, 0x00AA00), Xmas.color(0xAAAAFF, 0x55FF55), Xmas.color(0x000055, 0x005500));
            if (_flags[idx]) {
                drawFlag(dc, x, y);
            }
            return;
        }

        dc.setColor(0x555555, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x + 1, y + 1, _cellSize - 1, _cellSize - 1);

        if (_mines[idx]) {
            Gfx.orb(dc, x + _cellSize / 2, y + _cellSize / 2, _cellSize / 3, 0xFF0000, 0xFFFFFF, 0x550000);
            return;
        }

        var count = _counts[idx];
        if (count > 0) {
            dc.setColor(count == 1 ? 0x55FFFF : (count == 2 ? 0x55FF55 : (count == 3 ? 0xFF5555 : 0xFFFF55)), Graphics.COLOR_TRANSPARENT);
            dc.drawText(x + _cellSize / 2, y + _cellSize / 2, Graphics.FONT_XTINY, count.toString(), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

}
