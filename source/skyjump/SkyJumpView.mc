import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Timer;
import Toybox.Math;
import Toybox.Lang;

// Endless vertical jumper. The jumper bounces on its own; steer it
// left/right (UP/DOWN keys on button-only watches, left/right taps on touch
// screens) and climb as high as possible. Falling off the bottom ends the run.
(:extraGames :extendedCode)
class SkyJumpView extends WatchUi.View {

    private const HIGH_SCORE_KEY = "skyjump_high";
    private const TICK_MS = 33;
    private const GRAVITY = 0.42;
    private const BOUNCE = -9.2;
    private const PLATFORMS = 7;
    private const PLATFORM_W = 34;
    private const PLATFORM_H = 5;
    private const PLAYER_R = 6;
    private const STEER = 2.6;

    private var _width as Number = 0;
    private var _height as Number = 0;
    private var _gapMultiplier as Float = 1.0;

    private var _px as Float = 0.0;
    private var _py as Float = 0.0;
    private var _vx as Float = 0.0;
    private var _vy as Float = 0.0;
    private var _platX as Array<Float> = [];
    private var _platY as Array<Float> = [];

    private var _climbed as Float = 0.0;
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
        resetGame();
    }

    // Larger multiplier = platforms further apart = harder.
    function setDifficulty(gapMultiplier as Float) as Void {
        _gapMultiplier = gapMultiplier;
        resetGame();
    }

    function resetGame() as Void {
        _platX = [];
        _platY = [];
        var gap = gapSize();
        for (var i = 0; i < PLATFORMS; i++) {
            _platX.add(randomPlatformX());
            _platY.add(_height - 14.0 - i * gap);
        }
        // Guaranteed landing spot under the start position.
        _platX[0] = _width / 2.0 - PLATFORM_W / 2.0;
        _px = _width / 2.0;
        _py = _platY[0] - PLAYER_R - PLATFORM_H;
        _vx = 0.0;
        _vy = BOUNCE;
        _climbed = 0.0;
        _gameOver = false;
        WatchUi.requestUpdate();
    }

    private function gapSize() as Float {
        return (_height * 0.15) * _gapMultiplier;
    }

    private function randomPlatformX() as Float {
        return (Math.rand() % (_width - PLATFORM_W)).toFloat();
    }

    function steer(direction as Number) as Void {
        _vx += direction * STEER;
    }

    function onShow() as Void {
        var t = new Timer.Timer();
        t.start(method(:onTick), TICK_MS, true);
        _timer = t;
    }

    function onHide() as Void {
        var t = _timer;
        if (t != null) {
            t.stop();
            _timer = null;
        }
    }

    function onTick() as Void {
        if (!_gameOver) {
            update();
        }
        WatchUi.requestUpdate();
    }

    private function update() as Void {
        _vx *= 0.9;
        _px += _vx;
        if (_px < 0) {
            _px += _width;
        } else if (_px > _width) {
            _px -= _width;
        }

        var prevY = _py;
        _vy += GRAVITY;
        _py += _vy;

        if (_vy > 0) {
            for (var i = 0; i < PLATFORMS; i++) {
                var top = _platY[i];
                if (prevY + PLAYER_R <= top && _py + PLAYER_R >= top &&
                    _px >= _platX[i] - PLAYER_R && _px <= _platX[i] + PLATFORM_W + PLAYER_R) {
                    _vy = BOUNCE;
                    break;
                }
            }
        }

        // Keep the jumper in the upper part of the screen by scrolling the world down.
        var limit = _height * 0.4;
        if (_py < limit) {
            var shift = limit - _py;
            _py = limit;
            _climbed += shift;
            var highest = _height.toFloat();
            for (var i = 0; i < PLATFORMS; i++) {
                _platY[i] += shift;
            }
            for (var i = 0; i < PLATFORMS; i++) {
                if (_platY[i] < highest) {
                    highest = _platY[i];
                }
            }
            for (var i = 0; i < PLATFORMS; i++) {
                if (_platY[i] > _height) {
                    highest -= gapSize();
                    _platY[i] = highest;
                    _platX[i] = randomPlatformX();
                }
            }
        }

        if (_py - PLAYER_R > _height) {
            _gameOver = true;
            HighScores.submit(HIGH_SCORE_KEY, score());
            _highScore = HighScores.get(HIGH_SCORE_KEY);
        }
    }

    private function score() as Number {
        return (_climbed / 10.0).toNumber();
    }

    (:richGfx)
    function onUpdate(dc as Dc) as Void {
        Gfx.bg(dc, 0x000055, 0x0000AA);
        Gfx.stars(dc);

        for (var i = 0; i < PLATFORMS; i++) {
            Gfx.tile(dc, _platX[i], _platY[i], PLATFORM_W, PLATFORM_H, 0x55FF00, 0xAAFF55, 0x00AA00);
        }

        if (!Xmas.draw(dc, :snowman, _px - PLAYER_R * 3 / 2, _py - PLAYER_R * 2, PLAYER_R * 3, PLAYER_R * 3)) {
            Gfx.orb(dc, _px, _py, PLAYER_R, _gameOver ? 0xFF0000 : 0xFFAA00, 0xFFFFAA, 0xAA5500);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(_px - PLAYER_R / 3, _py, PLAYER_R / 6 + 1);
            dc.fillCircle(_px + PLAYER_R / 3, _py, PLAYER_R / 6 + 1);
        }

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var label = score().toString() + "  Best:" + _highScore.toString();
        Gfx.plate(dc, _width / 2, _height / 12, Graphics.FONT_XTINY, label, Graphics.COLOR_WHITE);
        if (_gameOver) {
            dc.drawText(_width / 2, _height / 2, Graphics.FONT_SMALL, WatchUi.loadResource(Rez.Strings.skyjump_over) as String, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    function isGameOver() as Boolean {
        return _gameOver;
    }

    function width() as Number {
        return _width;
    }

    // Original flat drawing for the low-memory watches.
    (:plainGfx)
    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        dc.setColor(Graphics.COLOR_GREEN, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < PLATFORMS; i++) {
            dc.fillRoundedRectangle(_platX[i], _platY[i], PLATFORM_W, PLATFORM_H, 2);
        }

        dc.setColor(_gameOver ? Graphics.COLOR_RED : Graphics.COLOR_ORANGE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(_px, _py, PLAYER_R);
        // Orange is black on two-colour screens (Instinct): the outline keeps the ball visible.
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(_px, _py, PLAYER_R);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var label = score().toString() + "  Best:" + _highScore.toString();
        dc.drawText(_width / 2, 2, Graphics.FONT_XTINY, label, Graphics.TEXT_JUSTIFY_CENTER);
        if (_gameOver) {
            dc.drawText(_width / 2, _height / 2, Graphics.FONT_SMALL, WatchUi.loadResource(Rez.Strings.skyjump_over) as String, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

}
