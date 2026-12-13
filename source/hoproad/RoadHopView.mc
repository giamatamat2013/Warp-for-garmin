import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Timer;
import Toybox.Math;
import Toybox.Lang;

// Road Hop: get the frog across three lanes of traffic to the grass at the top.
// UP and DOWN hop forward and back, LEFT and RIGHT sidestep. Watches with only two
// buttons press ENTER to swap UP/DOWN over to sidesteps. Each crossing speeds up the road.
(:bigGames :extendedCode)
class RoadHopView extends WatchUi.View {

    private const HIGH_SCORE_KEY = "roadhop_high";
    private const TICK_MS = 33;
    private const COLS = 7;
    private const LANES = 7;
    private const START_ROW = LANES + 1;
    private const LIVES = 3;
    private const CARS_PER_LANE = 3;
    private const CAR_COLORS = [Graphics.COLOR_RED, Graphics.COLOR_ORANGE, Graphics.COLOR_YELLOW, Graphics.COLOR_BLUE];

    private var _width as Number = 0;
    private var _height as Number = 0;
    private var _colW as Number = 1;
    private var _rowH as Number = 1;
    private var _carW as Number = 1;
    private var _period as Number = 1;

    private var _col as Number = 3;
    private var _row as Number = START_ROW;
    private var _furthest as Number = START_ROW;
    private var _laneOffset as Array<Number> = [];
    private var _laneSpeed as Array<Number> = [];
    private var _laneDir as Array<Number> = [];

    private var _score as Number = 0;
    private var _highScore as Number = 0;
    private var _lives as Number = LIVES;
    private var _level as Number = 1;
    private var _sideways as Boolean = false;
    private var _flash as Number = 0;
    private var _gameOver as Boolean = false;
    private var _timer as Timer.Timer?;

    function initialize() {
        View.initialize();
        _highScore = HighScores.get(HIGH_SCORE_KEY);
    }

    function onLayout(dc as Dc) as Void {
        _width = dc.getWidth();
        _height = dc.getHeight();
        _colW = _width / COLS;
        _rowH = _height / (LANES + 2);
        _carW = _colW * 3 / 2;
        _period = _width + _carW + _colW * 2;
        resetGame();
    }

    function resetGame() as Void {
        _score = 0;
        _lives = LIVES;
        _level = 1;
        _sideways = false;
        _gameOver = false;
        _laneOffset = [];
        _laneSpeed = [];
        _laneDir = [];
        for (var l = 0; l < LANES; l++) {
            _laneOffset.add((Math.rand() % _period).abs());
            _laneDir.add(l % 2 == 0 ? 1 : -1);
            _laneSpeed.add(0);
        }
        setSpeeds();
        respawn();
        WatchUi.requestUpdate();
    }

    private function setSpeeds() as Void {
        for (var l = 0; l < LANES; l++) {
            var speed = 2 + (l % 3) + (_level - 1) / 2;
            _laneSpeed[l] = speed > 7 ? 7 : speed;
        }
    }

    private function respawn() as Void {
        _col = COLS / 2;
        _row = START_ROW;
        _furthest = START_ROW;
    }

    function onShow() as Void {
        _timer = new Timer.Timer();
        _timer.start(method(:onTick), TICK_MS, true);
    }

    function onHide() as Void {
        if (_timer != null) {
            _timer.stop();
            _timer = null;
        }
    }

    function onTick() as Void {
        if (!_gameOver) {
            update();
        }
        WatchUi.requestUpdate();
    }

    function isGameOver() as Boolean {
        return _gameOver;
    }

    private function update() as Void {
        for (var l = 0; l < LANES; l++) {
            _laneOffset[l] = wrap(_laneOffset[l] + _laneDir[l] * _laneSpeed[l], _period);
        }
        if (_flash > 0) {
            _flash -= 1;
        }
        if (_row >= 1 && _row <= LANES && hitByCar()) {
            loseLife();
        }
    }

    private function wrap(v as Number, p as Number) as Number {
        return ((v % p) + p) % p;
    }

    // Left edge of car i in lane l (cars wrap around the screen).
    private function carLeft(l as Number, i as Number) as Number {
        return wrap(_laneOffset[l] + i * (_period / CARS_PER_LANE), _period) - _carW;
    }

    private function hitByCar() as Boolean {
        var l = _row - 1;
        var fx = _col * _colW + _colW / 2;
        var half = _colW * 3 / 10;
        for (var i = 0; i < CARS_PER_LANE; i++) {
            var left = carLeft(l, i);
            if (left < fx + half && left + _carW > fx - half) {
                return true;
            }
        }
        return false;
    }

    private function loseLife() as Void {
        _lives -= 1;
        _flash = 12;
        if (_lives <= 0) {
            endGame();
        } else {
            respawn();
        }
    }

    private function endGame() as Void {
        _gameOver = true;
        HighScores.submit(HIGH_SCORE_KEY, _score);
        _highScore = HighScores.get(HIGH_SCORE_KEY);
    }

    // Buttons: UP/DOWN hop (or sidestep after ENTER), LEFT/RIGHT sidestep.
    function hopUp() as Void {
        if (_sideways) {
            moveFrog(-1, 0);
        } else {
            moveFrog(0, -1);
        }
    }

    function hopDown() as Void {
        if (_sideways) {
            moveFrog(1, 0);
        } else {
            moveFrog(0, 1);
        }
    }

    // ENTER: starts a new game after the end, otherwise swaps UP/DOWN to sidesteps.
    function pressEnter() as Void {
        if (_gameOver) {
            resetGame();
            return;
        }
        _sideways = !_sideways;
        WatchUi.requestUpdate();
    }

    // Touch: the top third hops forward, the bottom third hops back, the middle sidesteps.
    function tapAt(x as Number, y as Number) as Void {
        if (_gameOver) {
            resetGame();
            return;
        }
        if (y < _height / 3) {
            moveFrog(0, -1);
        } else if (y > _height * 2 / 3) {
            moveFrog(0, 1);
        } else if (x < _width / 2) {
            moveFrog(-1, 0);
        } else {
            moveFrog(1, 0);
        }
    }

    function sidestep(dir as Number) as Void {
        moveFrog(dir, 0);
    }

    private function moveFrog(dc as Number, dr as Number) as Void {
        if (_gameOver || _flash > 0) {
            return;
        }
        var newCol = _col + dc;
        var newRow = _row + dr;
        if (newCol < 0 || newCol >= COLS || newRow < 0 || newRow > START_ROW) {
            return;
        }
        _col = newCol;
        _row = newRow;
        if (_row < _furthest) {
            _furthest = _row;
            _score += 10;
        }
        if (_row == 0) {
            _score += 50;
            _level += 1;
            setSpeeds();
            respawn();
        }
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Dc) as Void {
        Gfx.bg(dc, Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);

        var grass = Xmas.color(Graphics.COLOR_DK_GREEN, 0x5555AA);
        dc.setColor(grass, grass);
        dc.fillRectangle(0, 0, _width, _rowH);
        dc.fillRectangle(0, START_ROW * _rowH, _width, _rowH);
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_DK_GRAY);
        dc.fillRectangle(0, _rowH, _width, LANES * _rowH);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        for (var r = 2; r < START_ROW; r++) {
            for (var x = 0; x < _width; x += 24) {
                dc.fillRectangle(x, r * _rowH, 12, 2);
            }
        }

        var carH = _rowH * 2 / 3;
        for (var l = 0; l < LANES; l++) {
            var rowTop = (l + 1) * _rowH;
            for (var i = 0; i < CARS_PER_LANE; i++) {
                var cx = carLeft(l, i);
                Gfx.tile(dc, cx, rowTop + (_rowH - carH) / 2, _carW, carH, CAR_COLORS[(l + i) % CAR_COLORS.size()], 0xFFFFFF, 0x000000);
                dc.setColor(0x000055, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(cx + _carW / 3, rowTop + (_rowH - carH / 2) / 2, _carW / 3, carH / 2);
                Xmas.draw(dc, :gift, cx + _carW / 3, rowTop + (_rowH - carH / 2) / 2, _carW / 3, carH / 2);
            }
        }

        var fx = _col * _colW + _colW / 2;
        var fy = _row * _rowH + _rowH / 2;
        var fr = _colW * 3 / 10 + 1;
        if (_flash > 0 || !Xmas.draw(dc, :deer, fx - fr * 3 / 2, fy - fr * 3 / 2, fr * 3, fr * 3)) {
            Gfx.orb(dc, fx, fy, fr, _flash > 0 ? 0xFF0000 : 0x55FF00, 0xAAFFAA, 0x005500);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(fx - fr / 2, fy - fr * 2 / 3, fr / 3 + 1);
            dc.fillCircle(fx + fr / 2, fy - fr * 2 / 3, fr / 3 + 1);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(fx - fr / 2, fy - fr * 2 / 3, fr / 6 + 1);
            dc.fillCircle(fx + fr / 2, fy - fr * 2 / 3, fr / 6 + 1);
        }

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_width / 2, _rowH / 2, Graphics.FONT_XTINY,
            "Score " + _score.toString() + "  Lives " + _lives.toString(), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        var modeLabel = _sideways ? "L/R" : "U/D";
        dc.drawText(_width - 4, START_ROW * _rowH + _rowH / 2, Graphics.FONT_XTINY,
            "Lv " + _level.toString() + " " + modeLabel, Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

        if (_gameOver) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            TextStack.draw(dc, _width / 2, _height / 2, ["Game Over", "Best " + _highScore.toString() + "  Enter: again"], [Graphics.FONT_SMALL, Graphics.FONT_XTINY], 6);
        }
    }

}
