import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Timer;
import Toybox.Math;
import Toybox.Lang;

// Endless three-lane racer: switch lanes to avoid the bot cars coming down
// the road. Score is how many you dodge; the road speeds up over time, same
// ramp-up feel as Dino's obstacle speed.
(:extendedCode)
class RacingView extends WatchUi.View {

    private const HIGH_SCORE_KEY = "racing_high";
    private const DEFAULT_LANES = 3;
    private const CAR_WIDTH = 16;
    private const CAR_HEIGHT = 20;
    private const LANE_EASE = 0.4;
    private const BASE_SPEED = 2.5;
    private const BASE_MAX_SPEED = 6.5;

    private var _lanes as Number = DEFAULT_LANES;
    private var _width as Number = 0;
    private var _height as Number = 0;
    private var _roadLeft as Float = 0.0;
    private var _laneWidth as Float = 0.0;
    private var _roadTop as Float = 0.0;
    private var _roadBottom as Float = 0.0;
    private var _playerY as Float = 0.0;

    private var _laneIndex as Number = 1;
    private var _carX as Float = 0.0;

    private var _botLane as Array<Number>;
    private var _botY as Array<Float>;
    private var _botPassed as Array<Boolean>;
    private var _spawnCooldown as Number = 0;
    private var _spawnGapMultiplier as Float = 1.0;
    private var _speedMultiplier as Float = 1.0;

    private var _speed as Float = BASE_SPEED;
    private var _score as Number = 0;
    private var _highScore as Number = 0;
    private var _gameOver as Boolean = false;
    private var _timer as Timer.Timer?;

    function initialize() {
        View.initialize();
        _botLane = [];
        _botY = [];
        _botPassed = [];
        _highScore = HighScores.get(HIGH_SCORE_KEY);
    }

    function setDifficulty(spawnGapMultiplier as Float) as Void {
        _spawnGapMultiplier = spawnGapMultiplier;
    }

    function setSpeedMultiplier(multiplier as Float) as Void {
        _speedMultiplier = multiplier;
    }

    function onLayout(dc as Dc) as Void {
        _width = dc.getWidth();
        _height = dc.getHeight();
        layoutRoad();
        resetGame();
    }

    private function layoutRoad() as Void {
        var roadWidth = _width * 0.62;
        _roadLeft = (_width - roadWidth) / 2.0;
        _laneWidth = roadWidth / _lanes;
        _roadTop = 18.0;
        _roadBottom = _height - 6.0;
        _playerY = _roadBottom - CAR_HEIGHT - 4.0;
    }

    function setLaneCount(lanes as Number) as Void {
        _lanes = lanes;
        if (_width > 0) {
            layoutRoad();
        }
        resetGame();
    }

    private function laneCenterX(lane as Number) as Float {
        return _roadLeft + _laneWidth * (lane + 0.5);
    }

    function resetGame() as Void {
        _laneIndex = 1;
        _carX = laneCenterX(_laneIndex);
        _botLane = [];
        _botY = [];
        _botPassed = [];
        _spawnCooldown = 30;
        _speed = BASE_SPEED * _speedMultiplier;
        _score = 0;
        _gameOver = false;
        WatchUi.requestUpdate();
    }

    // Also doubles as the game-over restart, same as Dino's jump().
    function moveLane(dir as Number) as Void {
        if (_gameOver) {
            resetGame();
            return;
        }
        _laneIndex += dir;
        if (_laneIndex < 0) {
            _laneIndex = 0;
        } else if (_laneIndex >= _lanes) {
            _laneIndex = _lanes - 1;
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

    private function markGameOver() as Void {
        _gameOver = true;
        HighScores.submit(HIGH_SCORE_KEY, _score);
        _highScore = HighScores.get(HIGH_SCORE_KEY);
    }

    private function spawnBot() as Void {
        _botLane.add((Math.rand() % _lanes).abs());
        _botY.add(_roadTop - CAR_HEIGHT);
        _botPassed.add(false);
        _spawnCooldown = ((40 + (Math.rand() % 40).abs()) * _spawnGapMultiplier).toNumber();
    }

    private function updateGame() as Void {
        var targetX = laneCenterX(_laneIndex);
        _carX += (targetX - _carX) * LANE_EASE;

        var maxSpeed = BASE_MAX_SPEED * _speedMultiplier;
        if (_speed < maxSpeed) {
            _speed += 0.002;
        }

        _spawnCooldown -= 1;
        if (_spawnCooldown <= 0) {
            spawnBot();
        }

        var keptLane = [] as Array<Number>;
        var keptY = [] as Array<Float>;
        var keptPassed = [] as Array<Boolean>;
        var i = 0;
        while (i < _botY.size()) {
            var by = _botY[i] + _speed;
            var lane = _botLane[i];
            var passed = _botPassed[i];

            if (!passed && by > _playerY + CAR_HEIGHT) {
                passed = true;
                _score += 1;
            }

            var bx = laneCenterX(lane);
            var xOverlap = (_carX - CAR_WIDTH / 2.0 < bx + CAR_WIDTH / 2.0) && (_carX + CAR_WIDTH / 2.0 > bx - CAR_WIDTH / 2.0);
            var yOverlap = (by < _playerY + CAR_HEIGHT) && (by + CAR_HEIGHT > _playerY);
            if (xOverlap && yOverlap) {
                markGameOver();
            }

            if (by < _roadBottom + CAR_HEIGHT) {
                keptLane.add(lane);
                keptY.add(by);
                keptPassed.add(passed);
            }
            i++;
        }
        _botLane = keptLane;
        _botY = keptY;
        _botPassed = keptPassed;
    }

    private var _phase as Float = 0.0;
    private var _px as Number = 1;

    // Pixel style: everything snaps to a coarse grid, like 8-bit racers.
    (:richGfx)
    function setPixel(on as Boolean) as Void {
        _px = on ? (_width / 80 > 3 ? _width / 80 : 3) : 1;
        WatchUi.requestUpdate();
    }

    (:richGfx)
    private function snap(v as Numeric) as Number {
        return (v / _px).toNumber() * _px;
    }

    (:richGfx)
    private function rect(dc as Dc, x as Numeric, y as Numeric, w as Numeric, h as Numeric) as Void {
        var x0 = snap(x);
        var y0 = snap(y);
        var x1 = snap(x + w);
        var y1 = snap(y + h);
        dc.fillRectangle(x0, y0, x1 > x0 ? x1 - x0 : _px, y1 > y0 ? y1 - y0 : _px);
    }

    // Perspective: game depth u (0 = horizon, 1 = player line) to screen y.
    (:richGfx)
    private function depthY(u as Float) as Float {
        var hz = _height * 0.38;
        return hz + (_height * 0.86 - hz) * u * u;
    }

    (:richGfx)
    private function box(dc as Dc, x as Float, y as Float, w as Float, h as Float, f as Array<Float>, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        rect(dc, x + w * f[0], y + h * f[1], w * f[2] + 1, h * f[3] + 1);
    }

    // Rear view of a car, centred on cx with its bottom on by, scaled by s.
    (:richGfx)
    private function drawCar(dc as Dc, cx as Float, by as Float, s as Float, body as Number, light as Number, dark as Number, player as Boolean) as Void {
        var w = _width * 0.24 * s;
        var h = w * 0.72;
        var x = cx - w / 2;
        var y = by - h;
        box(dc, x, y, w, h, [0.04, 0.80, 0.22, 0.20], 0x111111);
        box(dc, x, y, w, h, [0.74, 0.80, 0.22, 0.20], 0x111111);
        box(dc, x, y, w, h, [0.14, 0.0, 0.72, 0.34], dark);
        box(dc, x, y, w, h, [0.18, 0.04, 0.64, 0.26], light);
        box(dc, x, y, w, h, [0.22, 0.10, 0.56, 0.14], 0xFF8888);
        box(dc, x, y, w, h, [0.0, 0.30, 1.0, 0.52], dark);
        box(dc, x, y, w, h, [0.02, 0.33, 0.96, 0.44], body);
        box(dc, x, y, w, h, [0.06, 0.40, 0.18, 0.16], 0xFFDD33);
        box(dc, x, y, w, h, [0.76, 0.40, 0.18, 0.16], 0xFFDD33);
        box(dc, x, y, w, h, [0.10, 0.44, 0.10, 0.08], 0xFF2200);
        box(dc, x, y, w, h, [0.80, 0.44, 0.10, 0.08], 0xFF2200);
        if (player) {
            box(dc, x, y, w, h, [0.47, 0.34, 0.06, 0.36], Graphics.COLOR_WHITE);
            box(dc, x, y, w, h, [0.38, 0.47, 0.24, 0.08], Graphics.COLOR_WHITE);
        }
    }

    // White pixel-style text with a dark outline, as on the reference HUD.
    (:richGfx)
    private function hudText(dc as Dc, x as Float, y as Float, font as Graphics.FontType, text as String, just as Number) as Void {
        dc.setColor(0x222244, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x - 1, y, font, text, just);
        dc.drawText(x + 1, y, font, text, just);
        dc.drawText(x, y - 1, font, text, just);
        dc.drawText(x, y + 2, font, text, just);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, text, just);
    }

    // Road as scanline rows of _px height (pixel style only).
    (:richGfx)
    private function drawPixelRoad(dc as Dc, cx as Float, hz as Float, roadHalf as Float) as Void {
        var depth = _height * 0.86 - hz;
        for (var y = snap(hz); y < _height; y += _px) {
            var u = Math.sqrt((y + _px / 2.0 - hz) / depth);
            var t = u * 8.0 - _phase + 2.0;
            var odd = t.toNumber() % 2 == 1;
            var w = roadHalf * u;
            dc.setColor(odd ? 0x3FA544 : 0x4CB650, Graphics.COLOR_TRANSPARENT);
            rect(dc, 0, y, _width, _px);
            dc.setColor(odd ? 0xE8333A : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            rect(dc, cx - w * 1.08 - 1, y, w * 2.16 + 2, _px);
            dc.setColor(0x5A5A62, Graphics.COLOR_TRANSPARENT);
            rect(dc, cx - w, y, w * 2, _px);
            if (odd && t - t.toNumber() > 0.5) {
                dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
                for (var lane = 1; lane < _lanes; lane++) {
                    var f = (lane * 2.0 / _lanes - 1.0) * 0.62;
                    rect(dc, cx + f * w - w * 0.025, y, w * 0.05, _px);
                }
            }
        }
    }

    (:richGfx)
    function onUpdate(dc as Dc) as Void {
        var cx = _width / 2.0;
        var hz = _height * 0.38;
        var len = _roadBottom - _roadTop;
        var roadHalf = _width * 0.42;
        var laneHalf = _laneWidth * _lanes / 2.0;

        // Sky bands, sun and skyline.
        var skies = [0x4A8FE7, 0x5C9DEB, 0x74B0F0, 0x9CCDF6];
        for (var b = 0; b < 4; b++) {
            dc.setColor(skies[b], skies[b]);
            rect(dc, 0, hz * b / 4, _width, hz / 4 + 1);
        }
        dc.setColor(0xFFEE99, Graphics.COLOR_TRANSPARENT);
        var sr = _width * 0.065;
        if (_px > 1) {
            for (var dy = -sr; dy < sr; dy += _px) {
                var hw = Math.sqrt(sr * sr - dy * dy);
                rect(dc, _width * 0.74 - hw, _height * 0.19 + dy, hw * 2, _px);
            }
        } else {
            dc.fillCircle(_width * 0.74, _height * 0.19, sr);
        }
        dc.setColor(0x5A78C0, Graphics.COLOR_TRANSPARENT);
        var tall = [6, 9, 7, 12, 8, 14, 10, 7, 11, 13, 9, 6, 10, 8];
        var bw = _width / 14.0;
        for (var b = 0; b < 14; b++) {
            var th = _height * tall[b] / 70.0;
            rect(dc, b * bw, hz - th, bw + 1, th);
        }

        // Ground and road in stripes that scroll toward the player.
        if (!_gameOver) {
            _phase += _speed / len * 8.0;
            if (_phase >= 2.0) {
                _phase -= 2.0;
            }
        }
        if (_px > 1) {
            drawPixelRoad(dc, cx, hz, roadHalf);
        }
        for (var k = -2; k < 14 && _px == 1; k++) {
            var u0 = (k + _phase) / 8.0;
            var u1 = u0 + 0.125;
            if (u1 <= 0.0) {
                continue;
            }
            if (u0 < 0.0) {
                u0 = 0.0;
            }
            var y0 = depthY(u0);
            var y1 = depthY(u1) + 1;
            if (y0 > _height) {
                break;
            }
            var odd = (k + 2) % 2 == 1;
            dc.setColor(odd ? 0x3FA544 : 0x4CB650, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(0, y0, _width, y1 - y0);
            var w0 = roadHalf * u0;
            var w1 = roadHalf * u1;
            var k0 = w0 * 1.08 + 1;
            var k1 = w1 * 1.08 + 1;
            dc.setColor(odd ? 0xE8333A : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[cx - k0, y0], [cx + k0, y0], [cx + k1, y1], [cx - k1, y1]]);
            dc.setColor(0x5A5A62, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[cx - w0, y0], [cx + w0, y0], [cx + w1, y1], [cx - w1, y1]]);
            if (odd) {
                // Short dashes: the near half of every other stripe.
                var ym = depthY(u0 + 0.06);
                var wm = roadHalf * (u0 + 0.06);
                dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
                for (var lane = 1; lane < _lanes; lane++) {
                    var f = (lane * 2.0 / _lanes - 1.0) * 0.62;
                    var d0 = wm * 0.025 + 0.5;
                    var d1 = w1 * 0.025 + 0.5;
                    dc.fillPolygon([[cx + f * wm - d0, ym], [cx + f * wm + d0, ym], [cx + f * w1 + d1, y1], [cx + f * w1 - d1, y1]]);
                }
            }
        }

        // Bot cars, far ones first; the player sits on depth 1.
        var bodies = [0x993333, 0xF0A020, 0xEEEEEE];
        var lights = [0xBB4444, 0xFFCC55, 0xFFFFFF];
        var darks = [0x331111, 0x885511, 0x333333];
        var i = 0;
        while (i < _botY.size()) {
            var u = (_botY[i] + CAR_HEIGHT - _roadTop) / len;
            if (u > 0.02) {
                var rel = (laneCenterX(_botLane[i]) - cx) / laneHalf * 0.62;
                var c = (_botLane[i] + i) % 3;
                drawCar(dc, cx + rel * roadHalf * u, depthY(u), u, bodies[c], lights[c], darks[c], false);
            }
            i++;
        }
        var pu = (_playerY + CAR_HEIGHT - _roadTop) / len;
        var prel = (_carX - cx) / laneHalf * 0.62;
        drawCar(dc, cx + prel * roadHalf * pu, depthY(pu), pu, 0xDD2222, 0xEE4444, 0x551111, true);

        if (_gameOver) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            TextStack.draw(dc, _width / 2, _height / 2, ["Crashed!", "Score: " + _score.toString() + "  Best: " + _highScore.toString()], [Graphics.FONT_SMALL, Graphics.FONT_TINY], 6);
            return;
        }
        hudText(dc, cx, _height * 0.03, Graphics.FONT_MEDIUM, _score.toString(), Graphics.TEXT_JUSTIFY_CENTER);
        hudText(dc, cx, _height * 0.12, Graphics.FONT_XTINY, "BEST " + _highScore, Graphics.TEXT_JUSTIFY_CENTER);
        hudText(dc, _width * 0.29, _height * 0.23, Graphics.FONT_XTINY, (_speed * 30).toNumber() + " KM/H", Graphics.TEXT_JUSTIFY_CENTER);
        hudText(dc, _width * 0.73, _height * 0.23, Graphics.FONT_XTINY, "STAGE " + (_score / 10 + 1), Graphics.TEXT_JUSTIFY_CENTER);
    }

    // Original flat drawing for the low-memory watches.
    (:plainGfx)
    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var roadWidth = _laneWidth * _lanes;
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_DK_GRAY);
        dc.fillRectangle(_roadLeft, _roadTop, roadWidth, _roadBottom - _roadTop);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        var lane;
        for (lane = 1; lane < _lanes; lane++) {
            var x = (_roadLeft + _laneWidth * lane).toNumber();
            dc.drawLine(x, _roadTop.toNumber(), x, _roadBottom.toNumber());
        }

        dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_RED);
        var i = 0;
        while (i < _botY.size()) {
            var bx = laneCenterX(_botLane[i]);
            dc.fillRectangle(bx - CAR_WIDTH / 2.0, _botY[i], CAR_WIDTH, CAR_HEIGHT);
            i++;
        }

        dc.setColor(Graphics.COLOR_BLUE, Graphics.COLOR_BLUE);
        dc.fillRectangle(_carX - CAR_WIDTH / 2.0, _playerY, CAR_WIDTH, CAR_HEIGHT);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        if (_gameOver) {
            TextStack.draw(dc, _width / 2, _height / 2, ["Crashed!", "Score: " + _score.toString() + "  Best: " + _highScore.toString()], [Graphics.FONT_SMALL, Graphics.FONT_TINY], 6);
        } else {
            dc.drawText(_width / 2, 2, Graphics.FONT_TINY, _score.toString() + "  Best:" + _highScore.toString(), Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

}
