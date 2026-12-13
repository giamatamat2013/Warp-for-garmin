import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Timer;
import Toybox.System;
import Toybox.Math;
import Toybox.Lang;

(:mediumGames :extendedCode)
class TetrisView extends WatchUi.View {

    private const HIGH_SCORE_KEY = "tetris_high";
    private const DEFAULT_COLS = 9;
    private const BASE_TICK_MS = 500;

    private var _width as Number = 0;
    private var _height as Number = 0;
    private var _boardLeft as Number = 0;
    private var _boardTop as Number = 0;
    private var _cellSize as Number = 0;
    private var _cols as Number = DEFAULT_COLS;
    private var _rows as Number = 10;

    private var _board as Array<Array<Number> >;

    private var _pieceType as Number = 0;
    private var _pieceRotation as Number = 0;
    private var _pieceRow as Number = 0;
    private var _pieceCol as Number = 0;
    private var _nextPieceType as Number = 0;

    private var _speedMultiplier as Float = 1.0;
    private var _startLevel as Number = 0;
    private var _level as Number = 0;
    private var _linesCleared as Number = 0;
    private var _score as Number = 0;
    private var _highScore as Number = 0;
    private var _gameOver as Boolean = false;
    private var _timer as Timer.Timer?;

    private var _colors as Array<Number>;

    function initialize() {
        View.initialize();
        _board = [];
        // face, highlight, shadow per piece type (all on the 64-color MIP palette)
        _colors = [
            0x00AAFF, 0x55FFFF, 0x0055AA,
            0xFFFF00, 0xFFFFAA, 0xAAAA00,
            0xAA00FF, 0xFF55FF, 0x5500AA,
            0x00AA00, 0x55FF55, 0x005500,
            0xFF0000, 0xFF5555, 0xAA0000,
            0x0000FF, 0x5555FF, 0x0000AA,
            0xFF5500, 0xFFAA00, 0xAA0000
        ];
        _highScore = HighScores.get(HIGH_SCORE_KEY);
        _nextPieceType = (Math.rand() % 7).abs();
    }

    function onLayout(dc as Dc) as Void {
        _width = dc.getWidth();
        _height = dc.getHeight();
        layoutBoard();
        resetGame();
    }

    private function layoutBoard() as Void {
        var boardWidth = BoardMetrics.squareBoardSize(_width, _height, 16);
        _cellSize = boardWidth / _cols;
        boardWidth = _cellSize * _cols;

        var isRound = BoardMetrics.isRoundScreen();
        var boardHeight = isRound ? (boardWidth * 1.3).toNumber() : (_height - 40);
        _rows = boardHeight / _cellSize;
        boardHeight = _cellSize * _rows;

        _boardLeft = (_width - boardWidth) / 2;
        _boardTop = (_height - boardHeight) / 2;
        if (_boardTop < 24) {
            _boardTop = 24;
        }
    }

    function setBoardSize(cols as Number) as Void {
        _cols = cols;
        if (_width > 0) {
            layoutBoard();
        }
        resetGame();
    }

    // Callback target for NumberKeypadDelegate — see item_grid_custom in
    // TetrisBoardSizeMenuDelegate.
    function onCustomBoardSize(value as Number) as Void {
        setBoardSize(value);
    }

    function setSpeedMultiplier(multiplier as Float) as Void {
        _speedMultiplier = multiplier;
        restartTimer();
    }

    function resetGame() as Void {
        _board = [];
        var r = 0;
        while (r < _rows) {
            var row = [] as Array<Number>;
            var c = 0;
            while (c < _cols) {
                row.add(0);
                c++;
            }
            _board.add(row);
            r++;
        }
        _level = _startLevel;
        _linesCleared = 0;
        _score = 0;
        _gameOver = false;
        _nextPieceType = (Math.rand() % 7).abs();
        spawnPiece();
        restartTimer();
        WatchUi.requestUpdate();
    }

    // Returns the 4 [row, col] offsets (within a small bounding box) for the
    // given piece type and rotation. Computed on demand instead of stored in
    // a nested table to keep Monkey C's generic typing simple.
    private function getPieceCells(type as Number, rotation as Number) as Array<Array<Number> > {
        if (type == 0) { // I
            if (rotation % 2 == 0) {
                return [[1, 0], [1, 1], [1, 2], [1, 3]];
            }
            return [[0, 2], [1, 2], [2, 2], [3, 2]];
        } else if (type == 1) { // O
            return [[0, 0], [0, 1], [1, 0], [1, 1]];
        } else if (type == 2) { // T
            var rr = rotation % 4;
            if (rr == 0) { return [[0, 1], [1, 0], [1, 1], [1, 2]]; }
            if (rr == 1) { return [[0, 1], [1, 1], [1, 2], [2, 1]]; }
            if (rr == 2) { return [[1, 0], [1, 1], [1, 2], [2, 1]]; }
            return [[0, 1], [1, 0], [1, 1], [2, 1]];
        } else if (type == 3) { // S
            if (rotation % 2 == 0) {
                return [[0, 1], [0, 2], [1, 0], [1, 1]];
            }
            return [[0, 1], [1, 1], [1, 2], [2, 2]];
        } else if (type == 4) { // Z
            if (rotation % 2 == 0) {
                return [[0, 0], [0, 1], [1, 1], [1, 2]];
            }
            return [[0, 2], [1, 1], [1, 2], [2, 1]];
        } else if (type == 5) { // J
            var rrj = rotation % 4;
            if (rrj == 0) { return [[0, 0], [1, 0], [1, 1], [1, 2]]; }
            if (rrj == 1) { return [[0, 1], [0, 2], [1, 1], [2, 1]]; }
            if (rrj == 2) { return [[1, 0], [1, 1], [1, 2], [2, 2]]; }
            return [[0, 1], [1, 1], [2, 0], [2, 1]];
        }
        // L
        var rrl = rotation % 4;
        if (rrl == 0) { return [[0, 2], [1, 0], [1, 1], [1, 2]]; }
        if (rrl == 1) { return [[0, 1], [1, 1], [2, 1], [2, 2]]; }
        if (rrl == 2) { return [[1, 0], [1, 1], [1, 2], [2, 0]]; }
        return [[0, 0], [0, 1], [1, 1], [2, 1]];
    }

    private function canPlace(type as Number, rotation as Number, row as Number, col as Number) as Boolean {
        var cells = getPieceCells(type, rotation);
        var i = 0;
        while (i < cells.size()) {
            var r = row + cells[i][0];
            var c = col + cells[i][1];
            if (c < 0 || c >= _cols || r >= _rows) {
                return false;
            }
            if (r >= 0 && _board[r][c] != 0) {
                return false;
            }
            i++;
        }
        return true;
    }

    private function spawnPiece() as Void {
        _pieceType = _nextPieceType;
        _nextPieceType = (Math.rand() % 7).abs();
        _pieceRotation = 0;
        _pieceRow = -1;
        _pieceCol = (_cols - 4) / 2;
        if (!canPlace(_pieceType, _pieceRotation, _pieceRow, _pieceCol)) {
            markGameOver();
        }
    }

    private function markGameOver() as Void {
        _gameOver = true;
        HighScores.submit(HIGH_SCORE_KEY, _score);
        _highScore = HighScores.get(HIGH_SCORE_KEY);
    }

    function moveLeft() as Void {
        tryMove(0, -1);
    }

    function moveRight() as Void {
        tryMove(0, 1);
    }

    function rotate() as Void {
        if (_gameOver) {
            return;
        }
        var nextRotation = (_pieceRotation + 1) % 4;
        if (canPlace(_pieceType, nextRotation, _pieceRow, _pieceCol)) {
            _pieceRotation = nextRotation;
            WatchUi.requestUpdate();
        }
    }

    private function tryMove(dr as Number, dc as Number) as Void {
        if (_gameOver) {
            return;
        }
        var newRow = _pieceRow + dr;
        var newCol = _pieceCol + dc;
        if (canPlace(_pieceType, _pieceRotation, newRow, newCol)) {
            _pieceRow = newRow;
            _pieceCol = newCol;
            WatchUi.requestUpdate();
        }
    }

    function hardDrop() as Void {
        if (_gameOver) {
            resetGame();
            return;
        }
        while (canPlace(_pieceType, _pieceRotation, _pieceRow + 1, _pieceCol)) {
            _pieceRow += 1;
        }
        lockPiece();
        WatchUi.requestUpdate();
    }

    private function lockPiece() as Void {
        var cells = getPieceCells(_pieceType, _pieceRotation);
        var i = 0;
        while (i < cells.size()) {
            var r = _pieceRow + cells[i][0];
            var c = _pieceCol + cells[i][1];
            if (r >= 0) {
                _board[r][c] = _pieceType + 1;
            }
            i++;
        }
        clearLines();
        spawnPiece();
    }

    private function clearLines() as Void {
        var newBoard = [] as Array<Array<Number> >;
        var cleared = 0;
        var r = 0;
        while (r < _rows) {
            var full = true;
            var c = 0;
            while (c < _cols) {
                if (_board[r][c] == 0) {
                    full = false;
                    c = _cols;
                } else {
                    c++;
                }
            }
            if (!full) {
                newBoard.add(_board[r]);
            } else {
                cleared += 1;
            }
            r++;
        }
        if (cleared > 0) {
            var rebuilt = [] as Array<Array<Number> >;
            var j = 0;
            while (j < cleared) {
                var emptyRow2 = [] as Array<Number>;
                var c3 = 0;
                while (c3 < _cols) {
                    emptyRow2.add(0);
                    c3++;
                }
                rebuilt.add(emptyRow2);
                j++;
            }
            var k = 0;
            while (k < newBoard.size()) {
                rebuilt.add(newBoard[k]);
                k++;
            }
            _board = rebuilt;

            var points = [0, 100, 300, 500, 800] as Array<Number>;
            var idx = cleared;
            if (idx > 4) {
                idx = 4;
            }
            _score += points[idx] * (_level + 1);
            _linesCleared += cleared;
            var newLevel = _startLevel + _linesCleared / 10;
            if (newLevel != _level) {
                _level = newLevel;
                restartTimer();
            }
        }
    }

    function onShow() as Void {
        restartTimer();
    }

    function onHide() as Void {
        if (_timer != null) {
            _timer.stop();
            _timer = null;
        }
    }

    private function restartTimer() as Void {
        if (_timer != null) {
            _timer.stop();
        }
        _timer = new Timer.Timer();
        _timer.start(method(:onTimerTick), tickInterval(), true);
    }

    private function tickInterval() as Number {
        var factor = 1.0;
        var i = 0;
        while (i < _level && factor > 0.15) {
            factor *= 0.88;
            i++;
        }
        var interval = (BASE_TICK_MS * factor / _speedMultiplier).toNumber();
        if (interval < 80) {
            interval = 80;
        }
        return interval;
    }

    function onTimerTick() as Void {
        if (_gameOver) {
            return;
        }
        if (canPlace(_pieceType, _pieceRotation, _pieceRow + 1, _pieceCol)) {
            _pieceRow += 1;
        } else {
            lockPiece();
        }
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        Xmas.scene(dc);

        var boardW = _cellSize * _cols;
        var boardH = _cellSize * _rows;
        var right = _boardLeft + boardW;
        var bottom = _boardTop + boardH;

        // Dotted well with a two-tone frame
        dc.setColor(0x555555, Graphics.COLOR_TRANSPARENT);
        for (var gr = 1; gr < _rows; gr++) {
            for (var gc = 1; gc < _cols; gc++) {
                dc.fillRectangle(_boardLeft + gc * _cellSize - 1, _boardTop + gr * _cellSize - 1, 2, 2);
            }
        }
        dc.setColor(0x5555AA, Graphics.COLOR_TRANSPARENT);
        dc.drawRectangle(_boardLeft - 2, _boardTop - 2, boardW + 4, boardH + 4);
        dc.setColor(0x0000AA, Graphics.COLOR_TRANSPARENT);
        dc.drawRectangle(_boardLeft - 3, _boardTop - 3, boardW + 6, boardH + 6);

        for (var r = 0; r < _rows; r++) {
            for (var c = 0; c < _cols; c++) {
                if (_board[r][c] != 0) {
                    drawBlock(dc, _boardLeft + c * _cellSize, _boardTop + r * _cellSize, _cellSize - 1, _board[r][c] - 1);
                }
            }
        }

        if (!_gameOver) {
            var cells = getPieceCells(_pieceType, _pieceRotation);
            var ghostRow = _pieceRow;
            while (canPlace(_pieceType, _pieceRotation, ghostRow + 1, _pieceCol)) {
                ghostRow++;
            }
            dc.setColor(_colors[_pieceType * 3], Graphics.COLOR_TRANSPARENT);
            for (var i = 0; i < cells.size(); i++) {
                var gy = ghostRow + cells[i][0];
                if (gy >= 0) {
                    dc.drawRectangle(_boardLeft + (_pieceCol + cells[i][1]) * _cellSize + 1, _boardTop + gy * _cellSize + 1, _cellSize - 3, _cellSize - 3);
                }
            }
            for (var i = 0; i < cells.size(); i++) {
                var pr = _pieceRow + cells[i][0];
                if (pr >= 0) {
                    drawBlock(dc, _boardLeft + (_pieceCol + cells[i][1]) * _cellSize, _boardTop + pr * _cellSize, _cellSize - 1, _pieceType);
                }
            }
        }

        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(0xFFFF00, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_width / 2, _boardTop / 2, Graphics.FONT_XTINY, _score.toString(), center);
        if (_height - bottom >= 18) {
            Xmas.backing(dc, _width / 2, (bottom + _height) / 2, Graphics.FONT_XTINY, "BEST " + _highScore.toString());
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(_width / 2, (bottom + _height) / 2, Graphics.FONT_XTINY, "BEST " + _highScore.toString(), center);
        }

        drawNext(dc, right);

        if (_gameOver) {
            var line = dc.getFontHeight(Graphics.FONT_XTINY);
            var top = _height / 2 - line * 3 / 2 - 4;
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.fillRoundedRectangle(_boardLeft + 2, top, boardW - 4, line * 3 + 8, 8);
            dc.setColor(0xFF5555, Graphics.COLOR_TRANSPARENT);
            dc.drawRoundedRectangle(_boardLeft + 2, top, boardW - 4, line * 3 + 8, 8);
            dc.drawText(_width / 2, _height / 2 - line, Graphics.FONT_XTINY, "GAME OVER", center);
            dc.setColor(0xFFFF00, Graphics.COLOR_TRANSPARENT);
            dc.drawText(_width / 2, _height / 2, Graphics.FONT_XTINY, _score.toString(), center);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(_width / 2, _height / 2 + line, Graphics.FONT_XTINY, "BEST " + _highScore.toString(), center);
        }
    }

    // Beveled tile: highlight on the top/left, shadow on the bottom/right.
    private function drawBlock(dc as Dc, x as Number, y as Number, size as Number, type as Number) as Void {
        var b = size / 7 + 1;
        dc.setColor(_colors[type * 3 + 1], Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x, y, size, size);
        dc.setColor(_colors[type * 3 + 2], Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x + b, y + b, size - b, size - b);
        dc.setColor(_colors[type * 3], Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x + b, y + b, size - 2 * b, size - 2 * b);
        if (Xmas.on()) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x, y, size, b);
        }
    }

    // Upcoming piece, beside the board when the side margin has room for it.
    private function drawNext(dc as Dc, right as Number) as Void {
        var margin = _width - right;
        var mini = (margin - 10) / 4;
        if (mini > _cellSize * 2 / 3) {
            mini = _cellSize * 2 / 3;
        }
        if (_gameOver || mini < 4) {
            return;
        }
        var cells = getPieceCells(_nextPieceType, 0);
        var wide = _nextPieceType == 0 ? 4 : (_nextPieceType == 1 ? 2 : 3);
        var x = right + 3 + (margin - 6 - wide * mini) / 2;
        var y = _height / 2 - (_nextPieceType == 0 ? mini * 3 / 2 : mini);
        for (var i = 0; i < cells.size(); i++) {
            drawBlock(dc, x + cells[i][1] * mini, y + cells[i][0] * mini, mini - 1, _nextPieceType);
        }
    }

}
