import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Timer;
import Toybox.Math;
import Toybox.System;
import Toybox.Lang;

// Tennis seen from behind the player. World coordinates: x from -1 to 1 across
// the court, depth d from 0 (far baseline, the watch) to 1 (near, the player).
(:bigGames :extendedCode)
class TennisView extends WatchUi.View {

    private const WINS_KEY = "tennis_wins";
    private const GAMES_TO_WIN = 3;
    private const REACH = 0.3;

    // Game state, by value.
    private const SERVE = 0;
    private const RALLY = 1;
    private const OVER = 2;

    private var _state as Number = 0;
    private var _playerX as Float = 0.0;
    private var _targetX as Float = 0.0;
    private var _aiX as Float = 0.0;
    private var _aiSpeed as Float = 0.016;
    private var _baseTicks as Number = 32;
    private var _speedMultiplier as Float = 1.0;

    // The shot in flight: from (x0, the hitter's baseline) to x1 in _ticks steps.
    private var _x0 as Float = 0.0;
    private var _x1 as Float = 0.0;
    private var _toPlayer as Boolean = false;
    private var _tick as Number = 0;
    private var _ticks as Number = 32;
    private var _rally as Number = 0;
    private var _swing as Number = 0; // ticks left of the racket swing

    private var _points as Array<Number> = [0, 0]; // player, watch
    private var _games as Array<Number> = [0, 0];
    private var _wait as Number = 0; // ticks until the watch serves
    private var _timer as Timer.Timer?;

    function initialize() {
        View.initialize();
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

    function isGameOver() as Boolean {
        return _state == OVER;
    }

    function setDifficulty(level as Array<Numeric>) as Void {
        _aiSpeed = level[0] as Float;
        _baseTicks = level[1] as Number;
    }

    function setSpeedMultiplier(multiplier as Float) as Void {
        _speedMultiplier = multiplier;
    }

    function resetGame() as Void {
        _points = [0, 0];
        _games = [0, 0];
        _playerX = 0.0;
        _targetX = 0.0;
        _aiX = 0.0;
        _state = SERVE;
        _wait = 0;
        WatchUi.requestUpdate();
    }

    function move(dx as Float) as Void {
        setTarget(_targetX + dx);
    }

    // Screen x of a touch, turned into a spot on the near baseline.
    function moveTo(screenX as Number) as Void {
        var w = System.getDeviceSettings().screenWidth;
        setTarget((screenX - w / 2) / (w * 0.36));
    }

    private function setTarget(x as Float) as Void {
        _targetX = x < -1.0 ? -1.0 : (x > 1.0 ? 1.0 : x);
    }

    // START or a tap: serve, swing hard, or play again.
    function action() as Void {
        if (_state == OVER) {
            resetGame();
        } else if (_state == SERVE) {
            if (!watchServes()) {
                serve(false);
            }
        } else {
            _swing = 8;
        }
    }

    // The serve changes sides every game.
    private function watchServes() as Boolean {
        return (_games[0] + _games[1]) % 2 == 1;
    }

    private function randomX() as Float {
        return (Math.rand() % 1601 - 800) / 1000.0;
    }

    private function serve(byWatch as Boolean) as Void {
        _rally = 0;
        _state = RALLY;
        shoot(byWatch ? _aiX : _playerX, randomX() * 0.7, byWatch, false);
    }

    private function shoot(from as Float, to as Float, toPlayer as Boolean, hard as Boolean) as Void {
        _x0 = from;
        _x1 = to;
        _toPlayer = toPlayer;
        _tick = 0;
        // Rallies get faster; a timed swing is faster still.
        var ticks = _baseTicks - _rally;
        if (ticks < _baseTicks * 3 / 5) {
            ticks = _baseTicks * 3 / 5;
        }
        if (hard) {
            ticks = ticks * 7 / 10;
        }
        _ticks = (ticks / _speedMultiplier).toNumber();
        _rally++;
    }

    function onTimerTick() as Void {
        var step = _targetX - _playerX;
        _playerX += step > 0.12 ? 0.12 : (step < -0.12 ? -0.12 : step);
        if (_swing > 0) {
            _swing--;
        }
        if (_state == SERVE && watchServes()) {
            _wait++;
            if (_wait > 24) {
                serve(true);
            }
        } else if (_state == RALLY) {
            // The watch runs to where the ball is going, or back to the middle.
            var aim = _toPlayer ? 0.0 : _x1;
            var d = aim - _aiX;
            _aiX += d > _aiSpeed ? _aiSpeed : (d < -_aiSpeed ? -_aiSpeed : d);
            _tick++;
            if (_tick >= _ticks) {
                arrive();
            }
        }
        WatchUi.requestUpdate();
    }

    private function arrive() as Void {
        if (_toPlayer) {
            var off = (_x1 - _playerX) / REACH;
            if (off < -1.0 || off > 1.0) {
                point(1);
                return;
            }
            // Where the ball meets the racket aims the return.
            var hard = _swing > 0;
            var to = off * (hard ? 0.95 : 0.75) + randomX() * 0.2;
            _swing = 6;
            shoot(_x1, to, false, hard);
        } else {
            var off = _x1 - _aiX;
            if (off < -REACH || off > REACH) {
                point(0);
                return;
            }
            shoot(_x1, randomX(), true, false);
        }
    }

    function point(who as Number) as Void {
        _state = SERVE;
        _wait = 0;
        _points[who]++;
        if (_points[who] >= 4 && _points[who] - _points[1 - who] >= 2) {
            _points = [0, 0];
            _games[who]++;
            if (_games[who] >= GAMES_TO_WIN) {
                _state = OVER;
                if (who == 0) {
                    HighScores.save(WINS_KEY, HighScores.get(WINS_KEY) + 1);
                }
            }
        }
    }

    function scoreText() as String {
        var p = _points[0];
        var a = _points[1];
        if (p >= 3 && a >= 3) {
            return p == a ? "Deuce" : (p > a ? "Advantage you" : "Advantage CPU");
        }
        var names = ["0", "15", "30", "40"];
        return names[p] + " - " + names[a];
    }

    // Screen position of a court point; the near half looks bigger.
    private function project(w as Number, h as Number, x as Float, d as Float) as [Numeric, Numeric] {
        var p = d * (0.6 + 0.4 * d);
        return [(w / 2 + x * w * (0.18 + 0.18 * p)).toNumber(), (h * (0.35 + 0.44 * p)).toNumber()];
    }

    private function courtLine(dc as Dc, x0 as Float, d0 as Float, x1 as Float, d1 as Float) as Void {
        var a = project(dc.getWidth(), dc.getHeight(), x0, d0);
        var b = project(dc.getWidth(), dc.getHeight(), x1, d1);
        dc.drawLine(a[0], a[1], b[0], b[1]);
    }

    private function drawPlayer(dc as Dc, x as Float, d as Float, size as Number, color as Number, swinging as Boolean) as Void {
        var p = project(dc.getWidth(), dc.getHeight(), x, d);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(p[0] - size / 2, p[1] - size, size, size, size / 3);
        dc.fillCircle(p[0], p[1] - size - size * 2 / 5, size * 2 / 5);
        // Racket: held to the side, swung up across the body on a hit.
        var rx = p[0] + (swinging ? 0 : size);
        var ry = p[1] - (swinging ? size * 8 / 5 : size / 2);
        dc.setPenWidth(2);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(p[0] + size / 3, p[1] - size / 2, rx, ry);
        dc.drawCircle(rx, ry, size * 2 / 5);
        dc.setPenWidth(1);
    }

    function onUpdate(dc as Dc) as Void {
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        var w = dc.getWidth();
        var h = dc.getHeight();
        if (_state == OVER) {
            var won = _games[0] > _games[1];
            Card.draw(dc, won ? "You Win!" : "Game Over", won ? Card.WIN : Card.LOSE,
                "Games " + _games[0] + " - " + _games[1], "Wins: " + HighScores.get(WINS_KEY));
            return;
        }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        Xmas.scene(dc);

        var a = project(w, h, -1.12, 0.0);
        var b = project(w, h, 1.12, 0.0);
        var c = project(w, h, 1.12, 1.0);
        var e = project(w, h, -1.12, 1.0);
        dc.setColor(0x005500, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([a, b, c, e]);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        courtLine(dc, -1.0, 0.0, 1.0, 0.0);
        courtLine(dc, -1.0, 1.0, 1.0, 1.0);
        courtLine(dc, -1.0, 0.0, -1.0, 1.0);
        courtLine(dc, 1.0, 0.0, 1.0, 1.0);
        courtLine(dc, -1.0, 0.25, 1.0, 0.25);
        courtLine(dc, -1.0, 0.75, 1.0, 0.75);
        courtLine(dc, 0.0, 0.25, 0.0, 0.75);

        drawPlayer(dc, _aiX, 0.0, w / 18, 0xFF5555, _toPlayer && _state == RALLY && _tick < 6);

        // The ball: a straight path, one bounce, and it rises to racket height.
        var s = _state == RALLY ? _tick.toFloat() / _ticks : 0.0;
        var bx = _state == RALLY ? _x0 + (_x1 - _x0) * s : (watchServes() ? _aiX : _playerX + 0.2);
        var bd = _state == RALLY ? (_toPlayer ? s : 1.0 - s) : (watchServes() ? 0.0 : 0.97);
        var lift = s < 0.7 ? Math.sin(s / 0.7 * Math.PI) : 0.6 * Math.sin((s - 0.7) / 0.6 * Math.PI);
        if (_state == SERVE) {
            lift = 0.4;
        }
        var ball = project(w, h, bx, bd);
        var scale = 0.5 + 0.5 * bd;
        var up = (lift * h * 0.16 * scale).toNumber();
        var r = (w / 36.0 * scale).toNumber() + 1;

        // Net, drawn over the far half; the ball goes over it.
        var left = project(w, h, -1.12, 0.5);
        var right = project(w, h, 1.12, 0.5);
        var netH = h / 16;
        dc.setPenWidth(1);
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        for (var x = left[0]; x <= right[0]; x += w / 24) {
            dc.drawLine(x, left[1] - netH, x, left[1]);
        }
        dc.drawLine(left[0], left[1] - netH / 2, right[0], left[1] - netH / 2);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(left[0], left[1] - netH - 1, right[0] - left[0], 3);

        drawPlayer(dc, _playerX, 1.0, w / 10, 0x00AAFF, _swing > 0);

        // Shadow on the court shows where the ball really is.
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(ball[0], ball[1], r * 2 / 3);
        if (!Xmas.draw(dc, :snowball, ball[0] - r, ball[1] - up - r * 2, r * 2, r * 2)) {
            dc.setColor(0xFFFF00, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(ball[0], ball[1] - up - r, r);
        }

        var middle = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(0xFFFF55, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 10 / 100, Graphics.FONT_XTINY, "Games " + _games[0] + " - " + _games[1], middle);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 19 / 100, Graphics.FONT_TINY, scoreText(), middle);
        if (_state == SERVE && !watchServes()) {
            dc.drawText(w / 2, h * 89 / 100, Graphics.FONT_XTINY, "START: serve", middle);
        }
    }
}
