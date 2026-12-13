import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Timer;
import Toybox.Math;
import Toybox.Lang;

(:mediumGames :extendedCode)
class WhackView extends WatchUi.View {

    private const HIGH_SCORE_KEY = "whack_best";
    private const TICK_MS = 33;
    private const ROUND_TICKS = 30000 / TICK_MS;
    private const BASE_VISIBLE_TICKS = 800 / TICK_MS;
    private const BASE_GAP_MIN_TICKS = 200 / TICK_MS;
    private const BASE_GAP_MAX_TICKS = 500 / TICK_MS;

    private var _width as Number = 0;
    private var _height as Number = 0;
    private var _boardLeft as Number = 0;
    private var _boardTop as Number = 0;
    private var _cellSize as Number = 0;

    private var _speedMultiplier as Float = 1.0;
    private var _moleIndex as Number = -1;
    private var _moleVisible as Boolean = false;
    private var _moleCountdown as Number = 0;
    private var _cursor as Number = 0;

    private var _score as Number = 0;
    private var _highScore as Number = 0;
    private var _elapsedTicks as Number = 0;
    private var _roundActive as Boolean = false;
    private var _timer as Timer.Timer?;
    private var _survival as Boolean = false;
    private var _lives as Number = 3;

    function initialize() {
        View.initialize();
        _highScore = HighScores.get(HIGH_SCORE_KEY);
    }

    function setSpeedMultiplier(multiplier as Float) as Void {
        _speedMultiplier = multiplier;
    }

    function setSurvival(survival as Boolean) as Void {
        _survival = survival;
        _highScore = HighScores.get(bestKey());
        startRound();
    }

    private function bestKey() as String {
        return _survival ? "whack_survival" : HIGH_SCORE_KEY;
    }

    function onLayout(dc as Dc) as Void {
        _width = dc.getWidth();
        _height = dc.getHeight();
        var boardSize = BoardMetrics.squareBoardSize(_width, _height, 16);
        _cellSize = boardSize / 3;
        boardSize = _cellSize * 3;
        _boardLeft = (_width - boardSize) / 2;
        _boardTop = (_height - boardSize) / 2;
    }

    function resetGame() as Void {
        startRound();
    }

    private function startRound() as Void {
        _score = 0;
        _elapsedTicks = 0;
        _moleIndex = -1;
        _moleVisible = false;
        _moleCountdown = randomGapTicks();
        _lives = 3;
        _roundActive = true;
        WatchUi.requestUpdate();
    }

    private function endRound() as Void {
        _roundActive = false;
        _moleVisible = false;
        HighScores.submit(bestKey(), _score);
        _highScore = HighScores.get(bestKey());
    }

    private function visibleTicks() as Number {
        var speed = _survival ? _speedMultiplier * (1.0 + _score * 0.03) : _speedMultiplier;
        var ticks = (BASE_VISIBLE_TICKS / speed).toNumber();
        return ticks < 5 ? 5 : ticks;
    }

    private function randomGapTicks() as Number {
        var minTicks = (BASE_GAP_MIN_TICKS / _speedMultiplier).toNumber();
        var maxTicks = (BASE_GAP_MAX_TICKS / _speedMultiplier).toNumber();
        if (maxTicks <= minTicks) {
            maxTicks = minTicks + 1;
        }
        return minTicks + (Math.rand() % (maxTicks - minTicks)).abs();
    }

    function onShow() as Void {
        if (!_roundActive) {
            startRound();
        }
        _timer = new Timer.Timer();
        _timer.start(method(:onTimerTick), TICK_MS, true);
    }

    function onHide() as Void {
        if (_timer != null) {
            _timer.stop();
            _timer = null;
        }
    }

    function onTimerTick() as Void {
        if (_roundActive) {
            updateGame();
        }
        WatchUi.requestUpdate();
    }

    private function updateGame() as Void {
        _elapsedTicks += 1;
        if (!_survival && _elapsedTicks >= ROUND_TICKS) {
            endRound();
            return;
        }

        _moleCountdown -= 1;
        if (_moleCountdown <= 0) {
            if (_moleVisible) {
                _moleVisible = false;
                _moleIndex = -1;
                _moleCountdown = randomGapTicks();
                if (_survival) {
                    _lives -= 1;
                    if (_lives <= 0) {
                        endRound();
                    }
                }
            } else {
                _moleIndex = (Math.rand() % 9).abs();
                _moleVisible = true;
                _moleCountdown = visibleTicks();
            }
        }
    }

    function handleTap(x as Number, y as Number) as Void {
        if (!_roundActive) {
            startRound();
            return;
        }
        if (x < _boardLeft || y < _boardTop) {
            return;
        }
        var col = (x - _boardLeft) / _cellSize;
        var row = (y - _boardTop) / _cellSize;
        if (col < 0 || col > 2 || row < 0 || row > 2) {
            return;
        }
        _cursor = row * 3 + col;
        whackCursor();
    }

    // Buttons: UP/DOWN step through the holes in order (reaches every hole even
    // with only two keys), LEFT/RIGHT move one column, ENTER whacks.
    function stepCursor(delta as Number) as Void {
        var idx = _cursor + delta;
        if (idx < 0) {
            idx = 0;
        } else if (idx > 8) {
            idx = 8;
        }
        _cursor = idx;
        WatchUi.requestUpdate();
    }

    function moveColumn(delta as Number) as Void {
        var col = _cursor % 3 + delta;
        if (col >= 0 && col <= 2) {
            _cursor = (_cursor / 3) * 3 + col;
            WatchUi.requestUpdate();
        }
    }

    function pressCursor() as Void {
        if (!_roundActive) {
            startRound();
            return;
        }
        whackCursor();
    }

    private function whackCursor() as Void {
        if (_moleVisible && _cursor == _moleIndex) {
            _score += 1;
            _moleVisible = false;
            _moleIndex = -1;
            _moleCountdown = randomGapTicks();
        }
        WatchUi.requestUpdate();
    }

    (:richGfx)
    function onUpdate(dc as Dc) as Void {
        Gfx.bg(dc, 0x005500, 0x00AA00);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        Gfx.plate(dc, _width / 2, _boardTop / 2, Graphics.FONT_XTINY, "Score: " + _score.toString() + (_survival ? "  Lives: " + _lives : "  Best: " + _highScore.toString()), Graphics.COLOR_WHITE);

        var holeRadius = _cellSize / 2 - 4;
        var r = 0;
        while (r < 3) {
            var c = 0;
            while (c < 3) {
                var idx = r * 3 + c;
                var cx = _boardLeft + c * _cellSize + _cellSize / 2;
                var cy = _boardTop + r * _cellSize + _cellSize / 2;
                dc.setColor(Xmas.color(0xAA5500, 0xFFFFFF), Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(cx, cy, holeRadius);
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(cx, cy, holeRadius - 4);
                if (_moleVisible && idx == _moleIndex && !Xmas.draw(dc, :santa, cx - holeRadius * 3 / 4, cy - holeRadius * 3 / 4, holeRadius * 3 / 2, holeRadius * 3 / 2)) {
                    var mr = holeRadius * 3 / 5;
                    Gfx.orb(dc, cx, cy, mr, 0xFFAA55, 0xFFFFAA, 0xAA5500);
                    dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
                    dc.fillCircle(cx - mr / 3, cy - mr / 5, mr / 7 + 1);
                    dc.fillCircle(cx + mr / 3, cy - mr / 5, mr / 7 + 1);
                    dc.setColor(0xFF5555, Graphics.COLOR_TRANSPARENT);
                    dc.fillCircle(cx, cy + mr / 4, mr / 5 + 1);
                }
                c++;
            }
            r++;
        }

        // Button cursor: a yellow ring around the selected hole.
        var cursorX = _boardLeft + (_cursor % 3) * _cellSize + _cellSize / 2;
        var cursorY = _boardTop + (_cursor / 3) * _cellSize + _cellSize / 2;
        dc.setColor(Graphics.COLOR_YELLOW, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(3);
        dc.drawCircle(cursorX, cursorY, holeRadius + 2);
        dc.setPenWidth(1);

        if (!_roundActive) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            TextStack.draw(dc, _width / 2, _height / 2, [_survival ? "Game Over" : "Time's Up!", "Score: " + _score.toString(), "Best: " + _highScore.toString()], [Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_TINY], 6);
        }
    }

    // Original flat drawing for the low-memory watches.
    (:plainGfx)
    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_width / 2, 2, Graphics.FONT_TINY, "Score: " + _score.toString() + (_survival ? "  Lives: " + _lives : "  Best: " + _highScore.toString()), Graphics.TEXT_JUSTIFY_CENTER);

        var holeRadius = _cellSize / 2 - 4;
        var r = 0;
        while (r < 3) {
            var c = 0;
            while (c < 3) {
                var idx = r * 3 + c;
                var cx = _boardLeft + c * _cellSize + _cellSize / 2;
                var cy = _boardTop + r * _cellSize + _cellSize / 2;
                dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(cx, cy, holeRadius);
                if (_moleVisible && idx == _moleIndex) {
                    dc.setColor(Graphics.COLOR_ORANGE, Graphics.COLOR_TRANSPARENT);
                    dc.fillCircle(cx, cy, (holeRadius * 0.6).toNumber());
                }
                c++;
            }
            r++;
        }

        // Button cursor: a yellow ring around the selected hole.
        var cursorX = _boardLeft + (_cursor % 3) * _cellSize + _cellSize / 2;
        var cursorY = _boardTop + (_cursor / 3) * _cellSize + _cellSize / 2;
        dc.setColor(Graphics.COLOR_YELLOW, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(cursorX, cursorY, holeRadius + 2);

        if (!_roundActive) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            TextStack.draw(dc, _width / 2, _height / 2, [_survival ? "Game Over" : "Time's Up!", "Score: " + _score.toString(), "Best: " + _highScore.toString()], [Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_TINY], 6);
        }
    }

}
