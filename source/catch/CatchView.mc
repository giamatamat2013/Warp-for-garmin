import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Timer;
import Toybox.Lang;
import Toybox.Math;

// Catch: slide the basket under falling fruit. Each fruit caught scores a point;
// each fruit that reaches the ground costs a life. The fruit falls faster as the
// score climbs.
(:extraGames :extendedCode)
class CatchView extends WatchUi.View {

    private const HIGH_SCORE_KEY = "catch_high";
    private const LIVES = 3;
    private const FRUIT = 12;
    private const START_GAP = 34;     // ticks between fruit at the start
    private const MIN_GAP = 12;
    private const MARGIN = 4.0;

    private var _width as Number = 0;
    private var _height as Number = 0;
    private var _basketW as Float = 0.0;
    private var _basketH as Float = 0.0;
    private var _basketY as Float = 0.0;
    private var _basketX as Float = 0.0;   // centre of the basket

    private var _fruitX as Array<Float>;   // left edge of each falling fruit
    private var _fruitY as Array<Float>;   // top edge
    private var _fruitSpeed as Array<Float>;

    private var _gap as Number = START_GAP;
    private var _cooldown as Number = 0;
    private var _score as Number = 0;
    private var _lives as Number = LIVES;
    private var _highScore as Number = 0;
    private var _gameOver as Boolean = false;
    private var _timer as Timer.Timer?;

    function initialize() {
        View.initialize();
        _fruitX = [];
        _fruitY = [];
        _fruitSpeed = [];
        _highScore = HighScores.get(HIGH_SCORE_KEY);
    }

    function onLayout(dc as Dc) as Void {
        _width = dc.getWidth();
        _height = dc.getHeight();
        _basketW = _width * 0.30;
        _basketH = _height * 0.09;
        _basketY = _height * 0.86 - _basketH;
        resetGame();
    }

    function resetGame() as Void {
        _fruitX = [];
        _fruitY = [];
        _fruitSpeed = [];
        _basketX = _width / 2.0;
        _gap = START_GAP;
        _cooldown = START_GAP;
        _score = 0;
        _lives = LIVES;
        _gameOver = false;
        WatchUi.requestUpdate();
    }

    // Button press: slide the basket one step (negative is left).
    function nudge(direction as Number) as Void {
        if (_gameOver) {
            resetGame();
            return;
        }
        moveBasketTo(_basketX + direction * _width * 0.12);
    }

    // Puts the basket under x (touch), keeping it on the watch face.
    function moveBasketTo(x as Float) as Void {
        if (_gameOver) {
            resetGame();
            return;
        }
        var range = BoardMetrics.xRangeAt(_width, _height, _basketY + _basketH, _basketW, MARGIN);
        var left = x - _basketW / 2.0;
        if (left < range[0]) {
            left = range[0];
        }
        if (left > range[1]) {
            left = range[1];
        }
        _basketX = left + _basketW / 2.0;
        WatchUi.requestUpdate();
    }

    // ENTER starts a new game after a game over.
    function restartIfOver() as Void {
        if (_gameOver) {
            resetGame();
        }
    }

    function onShow() as Void {
        _timer = new Timer.Timer();
        _timer.start(method(:onTimerTick), 33, true);
    }

    function onHide() as Void {
        if (_timer != null) {
            _timer.stop();
            _timer = null;
        }
    }

    function onTimerTick() as Void {
        if (!_gameOver) {
            updateGame();
        }
        WatchUi.requestUpdate();
    }

    private function spawnFruit() as Void {
        var range = BoardMetrics.xRangeAt(_width, _height, FRUIT * 1.0, FRUIT * 1.0, MARGIN);
        var r = (Math.rand() % 1000).abs() / 1000.0;
        var speed = 2.0 + _score * 0.15;
        if (speed > 6.0) {
            speed = 6.0;
        }
        _fruitX.add(range[0] + r * (range[1] - range[0]));
        _fruitY.add(-FRUIT * 1.0);
        _fruitSpeed.add(speed * (0.85 + (Math.rand() % 30).abs() / 100.0));
    }

    private function updateGame() as Void {
        _cooldown -= 1;
        if (_cooldown <= 0) {
            spawnFruit();
            _cooldown = _gap;
        }

        var keepX = [] as Array<Float>;
        var keepY = [] as Array<Float>;
        var keepSpeed = [] as Array<Float>;
        var half = _basketW / 2.0;
        for (var i = 0; i < _fruitY.size(); i++) {
            var x = _fruitX[i];
            var y = _fruitY[i] + _fruitSpeed[i];
            var caught = (y + FRUIT >= _basketY) && (y < _basketY + _basketH)
                && (x + FRUIT >= _basketX - half) && (x <= _basketX + half);
            if (caught) {
                _score += 1;
            } else if (y > _height) {
                _lives -= 1;
            } else {
                keepX.add(x);
                keepY.add(y);
                keepSpeed.add(_fruitSpeed[i]);
            }
        }
        _fruitX = keepX;
        _fruitY = keepY;
        _fruitSpeed = keepSpeed;

        _gap = START_GAP - _score * 2;
        if (_gap < MIN_GAP) {
            _gap = MIN_GAP;
        }

        if (_lives <= 0) {
            markGameOver();
        }
    }

    private function markGameOver() as Void {
        _gameOver = true;
        HighScores.submit(HIGH_SCORE_KEY, _score);
        _highScore = HighScores.get(HIGH_SCORE_KEY);
    }

    (:richGfx)
    function onUpdate(dc as Dc) as Void {
        Gfx.bg(dc, 0x000055, 0x0055AA);
        dc.setColor(Xmas.color(0x005500, 0xAAAAFF), Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, (_basketY + _basketH).toNumber(), _width, _height);

        // Fruit: a red apple with a green leaf.
        for (var i = 0; i < _fruitY.size(); i++) {
            var cx = (_fruitX[i] + FRUIT / 2.0).toNumber();
            var cy = (_fruitY[i] + FRUIT / 2.0).toNumber();
            if (!Xmas.draw(dc, :gift, cx - FRUIT / 2, cy - FRUIT / 2, FRUIT, FRUIT)) {
                Gfx.orb(dc, cx, cy, FRUIT / 2, 0xFF0000, 0xFFAAAA, 0xAA0000);
                dc.setColor(Graphics.COLOR_GREEN, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(cx, cy - FRUIT / 2 - 3, 2, 4);
            }
        }

        // Basket: an orange trapezoid with a yellow rim.
        var left = (_basketX - _basketW / 2.0).toNumber();
        var right = (_basketX + _basketW / 2.0).toNumber();
        var top = _basketY.toNumber();
        var bottom = (_basketY + _basketH).toNumber();
        var inset = (_basketW * 0.14).toNumber();
        dc.setColor(Xmas.color(Graphics.COLOR_ORANGE, 0xFF0000), Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[left, top], [right, top], [right - inset, bottom], [left + inset, bottom]]);
        dc.setColor(Xmas.color(Graphics.COLOR_YELLOW, 0xFFFFFF), Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(left, top, right - left, 3);
        dc.setColor(Xmas.color(0xAA5500, 0xAA0000), Graphics.COLOR_TRANSPARENT);
        for (var i = 1; i < 5; i++) {
            var x = left + (right - left) * i / 5;
            dc.drawLine(x, top + 3, x, bottom);
        }

        var hud = "Score " + _score.toString() + "  Lives " + _lives.toString() + "  Best " + _highScore.toString();
        Gfx.plate(dc, _width / 2, _height / 10, Graphics.FONT_XTINY, hud, Graphics.COLOR_WHITE);

        if (_gameOver) {
            TextStack.draw(dc, _width / 2, _height / 2,
                ["Game Over", "Score " + _score.toString() + "  Best " + _highScore.toString(), "Tap or Enter to play again"],
                [Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY], 6);
        }
    }

    // Original flat drawing for the low-memory watches.
    (:plainGfx)
    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        // Fruit: a red apple with a green leaf.
        for (var i = 0; i < _fruitY.size(); i++) {
            var cx = (_fruitX[i] + FRUIT / 2.0).toNumber();
            var cy = (_fruitY[i] + FRUIT / 2.0).toNumber();
            dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(cx, cy, FRUIT / 2);
            dc.setColor(Graphics.COLOR_GREEN, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(cx, cy - FRUIT / 2 - 3, 2, 4);
        }

        // Basket: an orange trapezoid with a yellow rim.
        var left = (_basketX - _basketW / 2.0).toNumber();
        var right = (_basketX + _basketW / 2.0).toNumber();
        var top = _basketY.toNumber();
        var bottom = (_basketY + _basketH).toNumber();
        var inset = (_basketW * 0.14).toNumber();
        dc.setColor(Graphics.COLOR_ORANGE, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[left, top], [right, top], [right - inset, bottom], [left + inset, bottom]]);
        dc.setColor(Graphics.COLOR_YELLOW, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(left, top, right - left, 3);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var hud = "Score " + _score.toString() + "  Lives " + _lives.toString() + "  Best " + _highScore.toString();
        dc.drawText(_width / 2, _height / 16, Graphics.FONT_XTINY, hud, Graphics.TEXT_JUSTIFY_CENTER);

        if (_gameOver) {
            TextStack.draw(dc, _width / 2, _height / 2,
                ["Game Over", "Score " + _score.toString() + "  Best " + _highScore.toString(), "Tap or Enter to play again"],
                [Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY], 6);
        }
    }

}
