import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Timer;
import Toybox.System;
import Toybox.Lang;
import Toybox.Math;

// 8 Ball. Ball 0 is the cue ball, 1..7 solids, 8, 9..15 stripes. Positions are
// relative to the table's top-left corner.
(:bigGames :extendedCode)
class PoolView extends WatchUi.View {

    private const WINS_KEY = "pool_wins";
    private const SUBSTEPS = 3;
    private const COLORS = [Graphics.COLOR_YELLOW, Graphics.COLOR_BLUE, Graphics.COLOR_RED,
        Graphics.COLOR_PURPLE, Graphics.COLOR_ORANGE, Graphics.COLOR_GREEN, Graphics.COLOR_DK_RED];
    private const RACK = [1, 9, 2, 10, 8, 3, 11, 4, 12, 5, 13, 6, 14, 7, 15];

    private const AIM = 0;
    private const POWER = 1;
    private const ROLLING = 2;
    private const OVER = 3;

    private var _width as Number = 0;
    private var _height as Number = 0;
    private var _left as Float = 0.0;
    private var _top as Float = 0.0;
    private var _tw as Float = 0.0;
    private var _th as Float = 0.0;
    private var _r as Float = 0.0;

    private var _x as Array<Float> = [];
    private var _y as Array<Float> = [];
    private var _vx as Array<Float> = [];
    private var _vy as Array<Float> = [];
    private var _on as Array<Boolean> = [];
    private var _sunk as Array<Number> = []; // pocketed during this shot

    private var _phase as Number = 0;
    private var _angle as Float = 0.0;
    private var _power as Float = 0.0;
    private var _powerStep as Float = 0.06;
    private var _player as Number = 0;
    private var _players as Number = 1; // 1 = against the watch
    private var _groups as Array<Number> = [0, 0]; // 0 open, 1 solids, 2 stripes
    private var _wasCleared as Boolean = false;
    private var _message as String = "";
    private var _cpuWait as Number = 0;
    private var _lastTurnMs as Number = 0;
    private var _timer as Timer.Timer?;

    function initialize() {
        View.initialize();
    }

    function onLayout(dc as Dc) as Void {
        _width = dc.getWidth();
        _height = dc.getHeight();
        _tw = (BoardMetrics.isRoundScreen() ? _width * 0.84 : _width - 12.0).toFloat();
        _th = _tw / 2;
        _left = (_width - _tw) / 2;
        _top = (_height - _th) / 2;
        _r = _tw / 56;
        resetGame();
    }

    function onShow() as Void {
        _timer = new Timer.Timer();
        _timer.start(method(:onTimerTick), 50, true);
    }

    function onHide() as Void {
        if (_timer != null) {
            _timer.stop();
            _timer = null;
        }
    }

    function setPlayers(players as Number) as Void {
        _players = players;
        resetGame();
    }

    function resetGame() as Void {
        _x = new Array<Float>[16];
        _y = new Array<Float>[16];
        _vx = new Array<Float>[16];
        _vy = new Array<Float>[16];
        _on = new Array<Boolean>[16];
        for (var i = 0; i < 16; i++) {
            _vx[i] = 0.0;
            _vy[i] = 0.0;
            _on[i] = true;
        }
        _x[0] = _tw * 0.25;
        _y[0] = _th / 2;
        var n = 0;
        for (var row = 0; row < 5; row++) {
            for (var i = 0; i <= row; i++) {
                var b = RACK[n];
                _x[b] = _tw * 0.68 + row * _r * 1.75;
                _y[b] = _th / 2 + (i * 2 - row) * _r * 1.02;
                n++;
            }
        }
        _player = 0;
        _groups = [0, 0];
        _phase = AIM;
        _angle = 0.0;
        _cpuWait = 0;
        _message = "";
        WatchUi.requestUpdate();
    }

    private function isCpuTurn() as Boolean {
        return _players == 1 && _player == 1;
    }

    // Repeated presses turn faster.
    function turn(dir as Number) as Void {
        if (_phase != AIM || isCpuTurn()) {
            return;
        }
        var now = System.getTimer();
        _angle += dir * ((now - _lastTurnMs < 300) ? 0.12 : 0.03);
        _lastTurnMs = now;
        _message = "";
        WatchUi.requestUpdate();
    }

    function pressEnter() as Void {
        if (_phase == OVER) {
            resetGame();
        } else if (isCpuTurn()) {
            return;
        } else if (_phase == AIM) {
            _phase = POWER;
            _power = 0.1;
            _powerStep = 0.06;
        } else if (_phase == POWER) {
            shoot(_power);
        }
        WatchUi.requestUpdate();
    }

    // Tap the table to aim; tap below it to set the power and shoot.
    function handleTap(x as Number, y as Number) as Void {
        if (_phase == AIM && !isCpuTurn() && y < _top + _th) {
            _angle = Math.atan2(y - _top - _y[0], x - _left - _x[0]).toFloat();
            _message = "";
            WatchUi.requestUpdate();
        } else {
            pressEnter();
        }
    }

    private function shoot(power as Float) as Void {
        var speed = _tw * (0.012 + power * 0.053);
        _vx[0] = (Math.cos(_angle) * speed).toFloat();
        _vy[0] = (Math.sin(_angle) * speed).toFloat();
        _sunk = [] as Array<Number>;
        _wasCleared = _groups[_player] != 0 && remaining(_groups[_player]) == 0;
        _message = "";
        _phase = ROLLING;
    }

    private function groupOf(ball as Number) as Number {
        return ball < 8 ? 1 : 2;
    }

    private function remaining(group as Number) as Number {
        var n = 0;
        for (var i = 1; i < 16; i++) {
            if (i != 8 && _on[i] && groupOf(i) == group) {
                n++;
            }
        }
        return n;
    }

    function onTimerTick() as Void {
        if (_phase == ROLLING) {
            for (var s = 0; s < SUBSTEPS; s++) {
                step();
            }
            if (!slowDown()) {
                endShot();
            }
        } else if (_phase == POWER) {
            _power += _powerStep;
            if (_power >= 1.0 || _power <= 0.0) {
                _powerStep = -_powerStep;
                _power += _powerStep;
            }
        } else if (_phase == AIM && isCpuTurn()) {
            if (_cpuWait == 0) {
                cpuAim();
            }
            _cpuWait++;
            if (_cpuWait > 20) {
                _cpuWait = 0;
                shoot(0.65);
            }
        } else {
            return;
        }
        WatchUi.requestUpdate();
    }

    private function step() as Void {
        var pocket = _r * 2.1;
        for (var i = 0; i < 16; i++) {
            if (!_on[i] || (_vx[i] == 0.0 && _vy[i] == 0.0)) {
                continue;
            }
            var x = _x[i] + _vx[i] / SUBSTEPS;
            var y = _y[i] + _vy[i] / SUBSTEPS;
            // Pockets: the four corners and the middle of the long sides.
            var px = x < _tw / 4 ? 0.0 : (x > _tw * 3 / 4 ? _tw : _tw / 2);
            var py = y < _th / 2 ? 0.0 : _th;
            if ((x - px) * (x - px) + (y - py) * (y - py) < pocket * pocket) {
                _on[i] = false;
                _vx[i] = 0.0;
                _vy[i] = 0.0;
                _sunk.add(i);
                continue;
            }
            if (x < _r || x > _tw - _r) {
                _vx[i] = -_vx[i] * 0.85;
                x = x < _r ? _r : _tw - _r;
            }
            if (y < _r || y > _th - _r) {
                _vy[i] = -_vy[i] * 0.85;
                y = y < _r ? _r : _th - _r;
            }
            _x[i] = x;
            _y[i] = y;

            for (var j = 0; j < 16; j++) {
                if (j != i && _on[j]) {
                    collide(i, j);
                }
            }
        }
    }

    // Equal masses: swap the velocity components along the line of centers.
    private function collide(i as Number, j as Number) as Void {
        var dx = _x[j] - _x[i];
        var dy = _y[j] - _y[i];
        var d2 = dx * dx + dy * dy;
        var min = _r * 2;
        if (d2 >= min * min || d2 == 0.0) {
            return;
        }
        var d = Math.sqrt(d2).toFloat();
        var nx = dx / d;
        var ny = dy / d;
        var rel = (_vx[i] - _vx[j]) * nx + (_vy[i] - _vy[j]) * ny;
        if (rel > 0) {
            _vx[i] -= rel * nx;
            _vy[i] -= rel * ny;
            _vx[j] += rel * nx;
            _vy[j] += rel * ny;
        }
        _x[j] = _x[i] + nx * min;
        _y[j] = _y[i] + ny * min;
    }

    // Applies friction; false once every ball has stopped.
    private function slowDown() as Boolean {
        var moving = false;
        var stop = _tw * _tw * 0.000002;
        for (var i = 0; i < 16; i++) {
            _vx[i] *= 0.97;
            _vy[i] *= 0.97;
            if (_vx[i] * _vx[i] + _vy[i] * _vy[i] < stop) {
                _vx[i] = 0.0;
                _vy[i] = 0.0;
            } else {
                moving = true;
            }
        }
        return moving;
    }

    private function endShot() as Void {
        var scratch = _sunk.indexOf(0) >= 0;
        if (_sunk.indexOf(8) >= 0) {
            var winner = (_wasCleared && !scratch) ? _player : 1 - _player;
            _phase = OVER;
            if (_players == 1) {
                _message = winner == 0 ? "You win!" : "Watch wins";
                if (winner == 0) {
                    HighScores.save(WINS_KEY, HighScores.get(WINS_KEY) + 1);
                }
            } else {
                _message = "Player " + (winner + 1) + " wins!";
            }
            return;
        }

        var keepTurn = false;
        for (var i = 0; i < _sunk.size(); i++) {
            var b = _sunk[i];
            if (b == 0) {
                continue;
            }
            if (_groups[_player] == 0 && !scratch) {
                _groups[_player] = groupOf(b);
                _groups[1 - _player] = 3 - groupOf(b);
            }
            keepTurn = keepTurn || groupOf(b) == _groups[_player];
        }
        if (scratch) {
            _on[0] = true;
            _x[0] = _tw * 0.25;
            _y[0] = _th / 2;
            _message = "Scratch!";
        }
        if (scratch || !keepTurn) {
            _player = 1 - _player;
        }
        _phase = AIM;
        aimAtTarget();
    }

    private function isTarget(ball as Number) as Boolean {
        if (!_on[ball]) {
            return false;
        }
        var group = _groups[_player];
        if (group == 0) {
            return ball != 8;
        }
        if (remaining(group) == 0) {
            return ball == 8;
        }
        return ball != 8 && groupOf(ball) == group;
    }

    private function aimAtTarget() as Void {
        for (var i = 1; i < 16; i++) {
            if (isTarget(i)) {
                _angle = Math.atan2(_y[i] - _y[0], _x[i] - _x[0]).toFloat();
                return;
            }
        }
    }

    // Picks the straightest ball-to-pocket shot, then misses a little.
    private function cpuAim() as Void {
        var best = -1.0;
        aimAtTarget();
        for (var i = 1; i < 16; i++) {
            if (!isTarget(i)) {
                continue;
            }
            for (var p = 0; p < 6; p++) {
                var dx = (p % 3) * _tw / 2 - _x[i];
                var dy = (p / 3) * _th - _y[i];
                var d = Math.sqrt(dx * dx + dy * dy).toFloat();
                if (d == 0.0) {
                    continue;
                }
                // Where the cue ball must touch to send the ball to the pocket.
                var cx = _x[i] - dx / d * _r * 2 - _x[0];
                var cy = _y[i] - dy / d * _r * 2 - _y[0];
                var c = Math.sqrt(cx * cx + cy * cy).toFloat();
                if (c == 0.0) {
                    continue;
                }
                var straight = (cx * dx + cy * dy) / (c * d);
                var score = straight / (1.0 + (c + d) / _tw);
                if (straight > 0.3 && score > best) {
                    best = score;
                    _angle = Math.atan2(cy, cx).toFloat();
                }
            }
        }
        _angle += (Math.rand() % 101 - 50) / 1000.0;
    }

    function onUpdate(dc as Dc) as Void {
        Gfx.bg(dc, Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        Gfx.tile(dc, _left - 8, _top - 8, _tw + 16, _th + 16, 0xAA5500, 0xFFAA55, 0x550000);
        dc.setColor(0x005500, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(_left - 2, _top - 2, _tw + 4, _th + 4);
        dc.setColor(0x00AA55, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(_left + 2, _top + 2, _tw - 4, _th - 4);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        for (var p = 0; p < 6; p++) {
            dc.fillCircle(_left + (p % 3) * _tw / 2, _top + (p / 3) * _th, _r * 1.7);
        }
        Xmas.draw(dc, :lights, _left - 8, _top - 8, _tw + 16, _th + 16);

        if ((_phase == AIM || _phase == POWER) && _on[0]) {
            var x = _left + _x[0];
            var y = _top + _y[0];
            var dx = Math.cos(_angle);
            var dy = Math.sin(_angle);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            for (var i = 2; i < 14; i += 2) {
                dc.fillCircle(x + dx * _r * i * 1.5, y + dy * _r * i * 1.5, 1);
            }
            var back = _r * (2 + (_phase == POWER ? _power * 4 : 0.0));
            dc.setColor(Xmas.color(0xFFAA55, 0xFF0000), Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(3);
            dc.drawLine(x - dx * back, y - dy * back, x - dx * (back + _r * 12), y - dy * (back + _r * 12));
            dc.setPenWidth(1);
        }

        for (var i = 0; i < 16; i++) {
            if (!_on[i]) {
                continue;
            }
            var x = _left + _x[i];
            var y = _top + _y[i];
            dc.setColor(0x005500, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x + 2, y + 2, _r);
            if (i == 0 || i > 8) {
                dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_WHITE);
                dc.fillCircle(x, y, _r);
                if (i > 8) {
                    dc.setColor(COLORS[i - 9], COLORS[i - 9]);
                    dc.fillRectangle(x - _r, y - _r / 2, _r * 2, _r + 1);
                }
            } else {
                var color = i == 8 ? Graphics.COLOR_BLACK : COLORS[i - 1];
                dc.setColor(color, color);
                dc.fillCircle(x, y, _r);
                if (i == 8) {
                    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
                    dc.fillCircle(x, y, 1);
                }
            }
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x - _r / 3, y - _r / 3, 1);
            Xmas.draw(dc, :cap, x - _r, y - _r, _r * 2, _r * 2);
        }

        var cx = _width / 2;
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var who = _players == 1 ? (_player == 0 ? "You" : "Watch") : "Player " + (_player + 1);
        var group = _groups[_player] == 1 ? " - solids" : (_groups[_player] == 2 ? " - stripes" : "");
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, _top / 2 + 2, Graphics.FONT_XTINY, _phase == OVER ? _message : who + group, center);
        var by = _height - _top / 2 - 4;
        if (_phase == POWER) {
            dc.drawRectangle(cx - _width / 4, by - 5, _width / 2, 10);
            dc.setColor(Graphics.COLOR_YELLOW, Graphics.COLOR_YELLOW);
            dc.fillRectangle(cx - _width / 4, by - 5, (_width / 2 * _power).toNumber(), 10);
        } else if (_phase == AIM) {
            var hint = isCpuTurn() ? "..." : "SHOOT";
            dc.drawText(cx, by, Graphics.FONT_XTINY, _message.equals("") ? hint : _message, center);
        }

        if (_phase == OVER) {
            Card.draw(dc, _message, _message.equals("Watch wins") ? Card.LOSE : Card.WIN, null, null);
        }
    }

}
