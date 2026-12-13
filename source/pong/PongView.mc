import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Timer;
import Toybox.System;
import Toybox.Math;
import Toybox.Lang;

(:extendedCode)
class PongView extends WatchUi.View {

    private const PADDLE_HEIGHT = 36;
    private const PADDLE_WIDTH = 6;
    private const PADDLE_MARGIN = 8;

    private var _aiSpeed as Float = 3.5;
    private var _ballSpeed as Float = 3.0;
    private var _speedMultiplier as Float = 1.0;
    // How many ticks the AI waits between looks at the ball. At 1 it tracks
    // every tick (perfect); higher values mean it chases stale information,
    // which is a robust way to make it miss (a fixed pixel aim-error instead
    // got absorbed by the paddle's own edge-of-court clamping and barely
    // changed the outcome).
    private var _aiReactionTicks as Number = 4;
    private var _aiTickCounter as Number = 0;
    private var _aiTarget as Float = 0.0;
    // Chance [0,1] that the AI decides to blow this shot outright, rolled
    // once per approach (see _aiHeadingToAi below).
    private var _aiMissChance as Float = 0.15;
    // When a miss is rolled, the AI stops tracking the ball entirely and
    // beelines for the far edge of the court instead — an aim-error offset
    // on the real target kept getting absorbed by clampToPlayfield whenever
    // the ball was already near a wall (common, given the steep paddle
    // angles), so this actively flees rather than just aiming badly.
    private var _aiMissActive as Boolean = false;
    private var _aiFleeTarget as Float = 0.0;
    private var _aiHeadingToAi as Boolean = false;
    // Turbo: 3x ball speed while START is held, reverting the instant it's
    // released. Only scales the ball's per-tick movement, not the stored
    // velocity, so paddle-deflection math (which reads that velocity's
    // magnitude) is unaffected and speed returns to normal cleanly on release.
    private var _boostActive as Boolean = false;

    private var _width as Number = 0;
    private var _height as Number = 0;
    private var _isRound as Boolean = false;
    private var _centerX as Float = 0.0;
    private var _centerY as Float = 0.0;
    private var _radius as Float = 0.0;

    private var _aiX as Float = 0.0;
    private var _playerX as Float = 0.0;

    private var _ballX as Float = 0.0;
    private var _ballY as Float = 0.0;
    private var _ballVelX as Float = 3.0;
    private var _ballVelY as Float = 2.0;

    private var _playerY as Float = 0.0;
    private var _aiY as Float = 0.0;

    private var _playerScore as Number = 0;
    private var _aiScore as Number = 0;

    private var _timer as Timer.Timer?;
    private var _flash as Number = 0; // frames left of the paddle-hit glow

    function initialize() {
        View.initialize();
    }

    function onLayout(dc as Dc) as Void {
        _width = dc.getWidth();
        _height = dc.getHeight();
        _centerX = _width / 2.0;
        _centerY = _height / 2.0;
        _radius = (_width < _height ? _width : _height) / 2.0;
        _isRound = (System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_ROUND);

        _aiX = PADDLE_MARGIN + PADDLE_WIDTH / 2.0;
        _playerX = _width - PADDLE_MARGIN - PADDLE_WIDTH / 2.0;

        _playerY = _centerY;
        _aiY = _centerY;
        _aiTarget = _centerY;
        resetBall();
    }

    // Half the vertical space available at horizontal position x, accounting
    // for the round bezel (full center-to-edge height on rectangular screens).
    private function verticalHalfRangeAt(x as Float) as Float {
        if (!_isRound) {
            return _centerY;
        }
        var dx = x - _centerX;
        var distSq = _radius * _radius - dx * dx;
        if (distSq <= 0) {
            return 0.0;
        }
        return Math.sqrt(distSq).toFloat();
    }

    private function clampToPlayfield(y as Float, x as Float) as Float {
        var half = PADDLE_HEIGHT / 2.0;
        var range = verticalHalfRangeAt(x);
        var minY = _centerY - range + half;
        var maxY = _centerY + range - half;
        if (minY > maxY) {
            return _centerY;
        }
        if (y < minY) { return minY; }
        if (y > maxY) { return maxY; }
        return y;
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
        updateGame();
        WatchUi.requestUpdate();
    }

    function getHeight() as Number {
        return _height;
    }

    // level: [aiSpeed, ballSpeed, aiReactionTicks, aiMissChance]
    function setDifficulty(level as Array<Numeric>) as Void {
        _aiSpeed = level[0] as Float;
        _ballSpeed = level[1] as Float;
        _aiReactionTicks = level[2] as Number;
        _aiMissChance = level[3] as Float;
    }

    function setSpeedMultiplier(multiplier as Float) as Void {
        _speedMultiplier = multiplier;
    }

    function setBoostActive(active as Boolean) as Void {
        _boostActive = active;
    }

    function setPlayerY(y as Number) as Void {
        _playerY = clampToPlayfield(y.toFloat(), _playerX);
    }

    function resetGame() as Void {
        _playerScore = 0;
        _aiScore = 0;
        _playerY = _centerY;
        _aiY = _centerY;
        resetBall();
    }

    function movePlayer(dy as Number) as Void {
        _playerY = clampToPlayfield(_playerY + dy, _playerX);
    }

    // Random float in [min, max), used to keep ball trajectories from
    // settling into a repeating loop.
    private function randomFloat(min as Float, max as Float) as Float {
        var r = (Math.rand() % 10000).abs() / 10000.0;
        return min + (max - min) * r;
    }

    private function resetBall() as Void {
        _ballX = _centerX;
        _ballY = _centerY;
        var speed = _ballSpeed * _speedMultiplier;
        _ballVelX = (_ballVelX > 0) ? -speed : speed;
        var angleFactor = randomFloat(0.35, 0.85);
        _ballVelY = (Math.rand() % 2 == 0) ? speed * angleFactor : -speed * angleFactor;
    }

    // Bounces the ball off a paddle. Where it hits sets the angle: the centre
    // sends it straight back and the edges send it out at the steepest angle.
    // Capped at 0.75 of the ball's speed so it never runs up the court edge to
    // edge, and the total speed stays the same.
    private function bounceFromPaddle(paddleY as Float) as Void {
        var speed = Math.sqrt(_ballVelX * _ballVelX + _ballVelY * _ballVelY).toFloat();
        var offset = (_ballY - paddleY) / (PADDLE_HEIGHT / 2.0);
        if (offset > 1.0) {
            offset = 1.0;
        } else if (offset < -1.0) {
            offset = -1.0;
        }
        var vy = offset * speed * 0.75 + randomFloat(-0.15, 0.15);
        var rest = speed * speed - vy * vy;
        var vxMag = (rest > 0.0) ? Math.sqrt(rest).toFloat() : 0.0;
        _ballVelX = (_ballVelX > 0) ? -vxMag : vxMag;
        _ballVelY = vy;
        _flash = 5;
    }

    private function updateGame() as Void {
        var half = PADDLE_HEIGHT / 2.0;

        var boost = _boostActive ? 3.0 : 1.0;
        _ballX += _ballVelX * boost;
        _ballY += _ballVelY * boost;

        var ballRange = verticalHalfRangeAt(_ballX);
        var ballTop = _centerY - ballRange;
        var ballBottom = _centerY + ballRange;
        if (_ballY <= ballTop) {
            _ballY = ballTop;
            _ballVelY = -_ballVelY;
        } else if (_ballY >= ballBottom) {
            _ballY = ballBottom;
            _ballVelY = -_ballVelY;
        }

        // Roll once per approach (the instant the ball turns toward the AI)
        // for whether this rally is a miss. On a miss, the AI picks the court
        // edge farthest from where the ball is heading and commits to it for
        // the whole approach — it actively runs away rather than aiming
        // badly, since a fixed offset on the real target kept getting pulled
        // back into range by clampToPlayfield.
        var headingToAiNow = _ballVelX < 0;
        if (headingToAiNow && !_aiHeadingToAi) {
            _aiMissActive = (randomFloat(0.0, 1.0) < _aiMissChance);
            if (_aiMissActive) {
                var range = verticalHalfRangeAt(_aiX);
                var edgeHalf = PADDLE_HEIGHT / 2.0;
                var minY = _centerY - range + edgeHalf;
                var maxY = _centerY + range - edgeHalf;
                _aiFleeTarget = (_ballY < _centerY) ? maxY : minY;
            }
        }
        _aiHeadingToAi = headingToAiNow;

        // AI paddle only re-reads the ball's position every _aiReactionTicks
        // ticks, then walks toward that (possibly stale) target in between.
        // A ball that keeps bouncing off the top/bottom walls (common given
        // steep paddle bounces) easily moves somewhere else entirely
        // during a long reaction gap, so a slow-reacting AI genuinely
        // misjudges instead of always eventually converging on the truth.
        _aiTickCounter += 1;
        if (_aiTickCounter >= _aiReactionTicks) {
            _aiTickCounter = 0;
            _aiTarget = _aiMissActive ? _aiFleeTarget : _ballY;
        }
        var aiSpeed = _aiSpeed;
        if (_aiY < _aiTarget) {
            _aiY += aiSpeed;
        } else if (_aiY > _aiTarget) {
            _aiY -= aiSpeed;
        }
        _aiY = clampToPlayfield(_aiY, _aiX);

        // AI paddle (left) collision
        if (_ballX <= PADDLE_MARGIN + PADDLE_WIDTH && _ballVelX < 0) {
            if (_ballY >= _aiY - half && _ballY <= _aiY + half) {
                bounceFromPaddle(_aiY);
            }
        }

        // Player paddle (right) collision
        if (_ballX >= _playerX - PADDLE_WIDTH / 2.0 && _ballVelX > 0) {
            if (_ballY >= _playerY - half && _ballY <= _playerY + half) {
                bounceFromPaddle(_playerY);
            }
        }

        if (_ballX < 0) {
            _aiScore += 1;
            resetBall();
        } else if (_ballX > _width) {
            _playerScore += 1;
            resetBall();
        }
    }

    // Older watches are short on memory and keep the plain look.
    (:legacyApi)
    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_width / 2, 2, Graphics.FONT_TINY, _aiScore.toString() + " : " + _playerScore.toString(), Graphics.TEXT_JUSTIFY_CENTER);

        var half = (PADDLE_HEIGHT / 2).toNumber();
        dc.fillRectangle(_aiX.toNumber() - PADDLE_WIDTH / 2, _aiY.toNumber() - half, PADDLE_WIDTH, PADDLE_HEIGHT);
        dc.fillRectangle(_playerX.toNumber() - PADDLE_WIDTH / 2, _playerY.toNumber() - half, PADDLE_WIDTH, PADDLE_HEIGHT);

        dc.fillCircle(_ballX.toNumber(), _ballY.toNumber(), 4);
    }

    // Neon arena: cyan is the player, pink is the watch.
    (:modernApi)
    function onUpdate(dc as Dc) as Void {
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        var cx = _width / 2;
        var cy = _height / 2;

        // Court lines and rim.
        Xmas.scene(dc);
        dc.setColor(0x0055AA, Graphics.COLOR_TRANSPARENT);
        for (var y = _height / 4; y < _height; y += _height / 14) {
            dc.fillRectangle(cx - 1, y, 3, _height / 28);
        }
        dc.setPenWidth(2);
        dc.drawCircle(cx, cy, _width / 6);
        dc.setPenWidth(4);
        if (_isRound) {
            dc.drawCircle(cx, cy, _radius.toNumber() - 2);
        } else {
            dc.drawRectangle(1, 1, _width - 2, _height - 2);
        }
        dc.setPenWidth(1);

        var scoreY = _height / 7;
        var middle = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(0xFF0055, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx - _width / 8, scoreY, Graphics.FONT_NUMBER_MILD, _aiScore.toString(), middle);
        dc.setColor(0x00FFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx + _width / 8, scoreY, Graphics.FONT_NUMBER_MILD, _playerScore.toString(), middle);

        // The paddle that was just hit flashes white.
        var aiHit = _flash > 0 && _ballVelX > 0;
        var playerHit = _flash > 0 && _ballVelX < 0;
        drawPaddle(dc, _aiX, _aiY, aiHit ? 0xFFFFFF : 0xFF0055, 0x550055);
        drawPaddle(dc, _playerX, _playerY, playerHit ? 0xFFFFFF : 0x00FFFF, 0x005555);
        if (_flash > 0) {
            _flash--;
        }

        // Comet tail behind the ball, longer while boosting.
        if (!Xmas.draw(dc, :snowball, _ballX - 6, _ballY - 6, 12, 12)) {
            var boost = _boostActive ? 3.0 : 1.0;
            dc.setColor(0xAA5500, Graphics.COLOR_TRANSPARENT);
            for (var i = 3; i > 0; i--) {
                dc.fillCircle((_ballX - _ballVelX * boost * i * 1.5).toNumber(),
                    (_ballY - _ballVelY * boost * i * 1.5).toNumber(), 5 - i);
            }
            dc.setColor(0xFFAA00, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(_ballX.toNumber(), _ballY.toNumber(), 6);
            dc.setColor(0xFFFFAA, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(_ballX.toNumber(), _ballY.toNumber(), 3);
        }
    }

    (:modernApi)
    private function drawPaddle(dc as Dc, x as Float, y as Float, color as Number, glow as Number) as Void {
        var left = x.toNumber() - PADDLE_WIDTH / 2;
        var top = y.toNumber() - PADDLE_HEIGHT / 2;
        if (Xmas.draw(dc, :cane, left, top, PADDLE_WIDTH, PADDLE_HEIGHT)) {
            return;
        }
        dc.setColor(glow, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(left - 3, top - 3, PADDLE_WIDTH + 6, PADDLE_HEIGHT + 6, 6);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(left, top, PADDLE_WIDTH, PADDLE_HEIGHT, 3);
    }

}
