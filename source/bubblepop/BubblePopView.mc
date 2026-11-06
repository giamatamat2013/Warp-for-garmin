import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Timer;
import Toybox.Math;
import Toybox.Lang;

// Bubble Pop: aim the shooter and fire bubbles into the grid. Three or more touching
// bubbles of one colour pop, and any bubbles left hanging from the top fall too.
// Every few shots the grid drops a row, so clear space quickly.
(:bigGames :extendedCode)
class BubblePopView extends WatchUi.View {

    private const HIGH_SCORE_KEY = "bubblepop_high";
    private const TICK_MS = 33;
    private const COLS = 8;
    private const ROWS = 12;
    private const EMPTY = -1;
    private const START_ROWS = 4;
    private const SHOTS_PER_DROP = 8;
    private const MAX_AIM = 1.35;
    private const AIM_STEP = 0.09;
    private const DR = [-1, 1, 0, 0];
    private const DC = [0, 0, -1, 1];
    private const COLORS = [Graphics.COLOR_RED, Graphics.COLOR_GREEN, Graphics.COLOR_BLUE,
        Graphics.COLOR_YELLOW, Graphics.COLOR_PURPLE];

    private var _width as Number = 0;
    private var _height as Number = 0;
    private var _cell as Number = 1;
    private var _top as Number = 0;
    private var _shooterX as Number = 0;
    private var _shooterY as Number = 0;

    private var _grid as Array<Number> = [];
    private var _aim as Float = 0.0;
    private var _flying as Boolean = false;
    private var _px as Float = 0.0;
    private var _py as Float = 0.0;
    private var _vx as Float = 0.0;
    private var _vy as Float = 0.0;
    private var _current as Number = 0;
    private var _next as Number = 0;
    private var _shots as Number = 0;
    private var _score as Number = 0;
    private var _highScore as Number = 0;
    private var _gameOver as Boolean = false;
    private var _timer as Timer.Timer?;

    function initialize() {
        View.initialize();
        _highScore = HighScores.get(HIGH_SCORE_KEY);
    }

    function onLayout(dc as Dc) as Void {
        _width = dc.getWidth();
        _height = dc.getHeight();
        _cell = _width / COLS;
        _top = 20;
        _shooterX = _width / 2;
        _shooterY = _height - _cell / 2 - 2;
        resetGame();
    }

    function resetGame() as Void {
        _grid = new Array<Number>[ROWS * COLS];
        var i = 0;
        while (i < _grid.size()) {
            _grid[i] = EMPTY;
            i++;
        }
        var r = 0;
        while (r < START_ROWS) {
            fillRow(r);
            r++;
        }
        _aim = 0.0;
        _flying = false;
        _shots = 0;
        _score = 0;
        _gameOver = false;
        _current = randomColor();
        _next = randomColor();
        WatchUi.requestUpdate();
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
        if (_flying) {
            advance();
        }
        WatchUi.requestUpdate();
    }

    function isGameOver() as Boolean {
        return _gameOver;
    }

    // Buttons: LEFT/UP turn the shooter left, RIGHT/DOWN turn it right.
    function aimBy(steps as Number) as Void {
        if (_gameOver) {
            return;
        }
        _aim = clampAim(_aim + steps * AIM_STEP);
        WatchUi.requestUpdate();
    }

    // Touch: turn the shooter toward the tap.
    function aimAt(x as Number, y as Number) as Void {
        if (_gameOver) {
            return;
        }
        _aim = clampAim(Math.atan2((x - _shooterX).toFloat(), (_shooterY - y).toFloat()));
        WatchUi.requestUpdate();
    }

    // Fires the bubble in the shooter; after a game over, starts a new one.
    function fire() as Void {
        if (_gameOver) {
            resetGame();
            return;
        }
        if (_flying) {
            return;
        }
        var speed = _cell * 0.5;
        _px = _shooterX.toFloat();
        _py = _shooterY.toFloat();
        _vx = Math.sin(_aim) * speed;
        _vy = -Math.cos(_aim) * speed;
        _flying = true;
        WatchUi.requestUpdate();
    }

    private function clampAim(a as Float) as Float {
        if (a < -MAX_AIM) {
            return -MAX_AIM;
        }
        if (a > MAX_AIM) {
            return MAX_AIM;
        }
        return a;
    }

    private function randomColor() as Number {
        return (Math.rand() % COLORS.size()).abs();
    }

    private function fillRow(r as Number) as Void {
        var c = 0;
        while (c < COLS) {
            _grid[slot(r, c)] = ((Math.rand() % 5).abs() == 0) ? EMPTY : randomColor();
            c++;
        }
    }

    private function slot(r as Number, c as Number) as Number {
        return r * COLS + c;
    }

    private function cellX(c as Number) as Number {
        return c * _cell + _cell / 2;
    }

    private function cellY(r as Number) as Number {
        return _top + r * _cell + _cell / 2;
    }

    private function occupied(r as Number, c as Number) as Boolean {
        if (r < 0 || r >= ROWS || c < 0 || c >= COLS) {
            return false;
        }
        return _grid[slot(r, c)] != EMPTY;
    }

    private function advance() as Void {
        _px += _vx;
        _py += _vy;
        var half = _cell / 2.0;
        if (_px < half) {
            _px = half + (half - _px);
            _vx = -_vx;
        } else if (_px > _width - half) {
            _px = (_width - half) - (_px - (_width - half));
            _vx = -_vx;
        }

        if (_py <= _top) {
            var topCol = clampCol((_px / _cell).toNumber());
            if (occupied(0, topCol)) {
                hitBubble(0, topCol);
            } else {
                placeAt(0, topCol);
            }
            return;
        }

        var limit = (_cell * 0.9) * (_cell * 0.9);
        var r = 0;
        while (r < ROWS) {
            var c2 = 0;
            while (c2 < COLS) {
                if (occupied(r, c2)) {
                    var dx = _px - cellX(c2);
                    var dy = _py - cellY(r);
                    if (dx * dx + dy * dy < limit) {
                        hitBubble(r, c2);
                        return;
                    }
                }
                c2++;
            }
            r++;
        }
    }

    private function clampCol(c as Number) as Number {
        if (c < 0) {
            return 0;
        }
        return c >= COLS ? COLS - 1 : c;
    }

    // The projectile touched a bubble: it sticks to the empty cell beside that
    // bubble which is nearest to where it is. If there is none, the shot is lost.
    private function hitBubble(r as Number, c as Number) as Void {
        var bestR = -1;
        var bestC = -1;
        var bestD = 0.0;
        var k = 0;
        while (k < 4) {
            var nr = r + DR[k];
            var nc = c + DC[k];
            if (nr >= 0 && nr < ROWS && nc >= 0 && nc < COLS && !occupied(nr, nc)) {
                var dx = _px - cellX(nc);
                var dy = _py - cellY(nr);
                var d = dx * dx + dy * dy;
                if (bestR < 0 || d < bestD) {
                    bestR = nr;
                    bestC = nc;
                    bestD = d;
                }
            }
            k++;
        }
        if (bestR < 0) {
            _flying = false;
            return;
        }
        placeAt(bestR, bestC);
    }

    private function placeAt(r as Number, c as Number) as Void {
        _grid[slot(r, c)] = _current;
        _flying = false;
        _current = _next;
        _next = randomColor();
        _shots += 1;
        popGroup(r, c);
        dropFloating();
        if (!anyBubbles()) {
            _score += 100;
            var k = 0;
            while (k < START_ROWS) {
                fillRow(k);
                k++;
            }
        }
        if (_shots % SHOTS_PER_DROP == 0) {
            dropRow();
        }
        checkDanger();
        WatchUi.requestUpdate();
    }

    // Pops the connected group of the new bubble's colour when it has three or more.
    private function popGroup(r as Number, c as Number) as Void {
        var colour = _grid[slot(r, c)];
        var seen = new [ROWS * COLS];
        var i = 0;
        while (i < seen.size()) {
            seen[i] = false;
            i++;
        }
        var stack = new [ROWS * COLS];
        var sp = 0;
        var group = [] as Array<Number>;
        stack[sp] = slot(r, c);
        sp += 1;
        seen[slot(r, c)] = true;
        while (sp > 0) {
            sp -= 1;
            var s = stack[sp] as Number;
            group.add(s);
            var gr = s / COLS;
            var gc = s % COLS;
            var k = 0;
            while (k < 4) {
                var nr = gr + DR[k];
                var nc = gc + DC[k];
                if (occupied(nr, nc) && !seen[slot(nr, nc)] && _grid[slot(nr, nc)] == colour) {
                    seen[slot(nr, nc)] = true;
                    stack[sp] = slot(nr, nc);
                    sp += 1;
                }
                k++;
            }
        }
        if (group.size() >= 3) {
            for (var g = 0; g < group.size(); g++) {
                _grid[group[g]] = EMPTY;
            }
            _score += 10 * group.size();
        }
    }

    // Bubbles no longer connected to the top row fall away.
    private function dropFloating() as Void {
        var attached = new [ROWS * COLS];
        var i = 0;
        while (i < attached.size()) {
            attached[i] = false;
            i++;
        }
        var stack = new [ROWS * COLS];
        var sp = 0;
        var c = 0;
        while (c < COLS) {
            if (occupied(0, c)) {
                attached[slot(0, c)] = true;
                stack[sp] = slot(0, c);
                sp += 1;
            }
            c++;
        }
        while (sp > 0) {
            sp -= 1;
            var s = stack[sp] as Number;
            var gr = s / COLS;
            var gc = s % COLS;
            var k = 0;
            while (k < 4) {
                var nr = gr + DR[k];
                var nc = gc + DC[k];
                if (occupied(nr, nc) && !attached[slot(nr, nc)]) {
                    attached[slot(nr, nc)] = true;
                    stack[sp] = slot(nr, nc);
                    sp += 1;
                }
                k++;
            }
        }
        var s2 = 0;
        while (s2 < _grid.size()) {
            if (_grid[s2] != EMPTY && !attached[s2]) {
                _grid[s2] = EMPTY;
                _score += 20;
            }
            s2++;
        }
    }

    private function anyBubbles() as Boolean {
        var i = 0;
        while (i < _grid.size()) {
            if (_grid[i] != EMPTY) {
                return true;
            }
            i++;
        }
        return false;
    }

    // Pushes the whole grid down one row and adds a fresh row at the top.
    private function dropRow() as Void {
        var r = ROWS - 1;
        while (r > 0) {
            var c = 0;
            while (c < COLS) {
                _grid[slot(r, c)] = _grid[slot(r - 1, c)];
                c++;
            }
            r--;
        }
        fillRow(0);
    }

    // The game ends when a bubble reaches the shooter's row.
    private function checkDanger() as Void {
        var r = 0;
        while (r < ROWS) {
            if (cellY(r) >= _shooterY - _cell) {
                var c = 0;
                while (c < COLS) {
                    if (occupied(r, c)) {
                        endGame();
                        return;
                    }
                    c++;
                }
            }
            r++;
        }
    }

    private function endGame() as Void {
        _gameOver = true;
        _flying = false;
        HighScores.submit(HIGH_SCORE_KEY, _score);
        _highScore = HighScores.get(HIGH_SCORE_KEY);
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_width / 2, 2, Graphics.FONT_XTINY, "Score: " + _score.toString() + "  Best: " + _highScore.toString(), Graphics.TEXT_JUSTIFY_CENTER);

        var radius = _cell / 2 - 1;
        var r = 0;
        while (r < ROWS) {
            var c = 0;
            while (c < COLS) {
                var k = _grid[slot(r, c)];
                if (k != EMPTY) {
                    dc.setColor(COLORS[k], COLORS[k]);
                    dc.fillCircle(cellX(c), cellY(r), radius);
                }
                c++;
            }
            r++;
        }

        if (!_flying && !_gameOver) {
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            var d = 1;
            while (d <= 5) {
                var dist = _cell * d;
                dc.fillCircle((_shooterX + Math.sin(_aim) * dist).toNumber(), (_shooterY - Math.cos(_aim) * dist).toNumber(), 2);
                d++;
            }
        }
        if (_flying) {
            dc.setColor(COLORS[_current], COLORS[_current]);
            dc.fillCircle(_px.toNumber(), _py.toNumber(), radius);
        }

        dc.setColor(COLORS[_current], COLORS[_current]);
        dc.fillCircle(_shooterX, _shooterY, radius);
        dc.setColor(COLORS[_next], COLORS[_next]);
        dc.fillCircle(_shooterX + _cell * 2, _shooterY, radius * 3 / 4);

        if (_gameOver) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            TextStack.draw(dc, _width / 2, _height / 2, ["Game Over", "Enter: new game"], [Graphics.FONT_SMALL, Graphics.FONT_XTINY], 6);
        }
    }

}
