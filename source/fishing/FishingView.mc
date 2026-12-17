import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Timer;
import Toybox.Math;
import Toybox.Lang;

// Fishing: a raft drops a line; steer the hook under the fish and reel them in.
// Deeper fish are worth more and refill the time bar; casts that catch in a row
// raise the combo. Positions are fractions: x of the width, depth of the water.
// Pixel art: sprites are rows of colour letters (k outline, w white, d eye,
// c cyan, b body, l light, . clear), p screen pixels per art pixel.
(:mediumGames :extendedCode)
class FishingView extends WatchUi.View {

    private const HIGH_SCORE_KEY = "fishing";
    private const FISH = 6;
    private const FULL = 600; // a full time bar: 30 s at 50 ms
    private const VALUES = [1, 3, 5];
    private const BODY = [0xE8B4D8, 0xF8F8FF, 0xD4D8EC];
    private const BELLY = [0xF4DCEE, 0xDCDCF0, 0xECEEF8];
    // Catch box half sizes per type, as fractions of the width and the water depth.
    private const DX = [0.06, 0.08, 0.13];
    private const DY = [0.06, 0.075, 0.1];
    private const DARK = 0x4B4B64;
    // 5x7 pixel font: 7 rows per glyph, each row's 5 bits stored as (char - 48).
    private const FONT = "0123456789COMBX+";
    private const GLYPHS = ">ACEIA>4<4444>>A1248OO2421A>26:BO22O@N11A>68@NAA>O124888>AA>AA>>AA?12<>A@@@A>>AAAAA>AKEEAAANAANAANAA:4:AA044O440";
    private const SPRITES = [[
            ".....kkkk....",
            "k...kbbbbkk..",
            "kk.kbbbwbbbbk",
            "kbkbbwwwbbdbk",
            "kbkbbbwbbbbbk",
            "kk.kllllllllk",
            "k...klllllkk.",
            ".....kkkkk..."], [
            "......kkkkkk......",
            "k...kkbbbbbbkk....",
            "kk.kbbbbbbbbkkk...",
            "kbkbbbbbbkbkwdkbk.",
            "kbkbbbbbbkbbkkbbbk",
            "klkllllllkllllllkk",
            "klkllllllkllllllk.",
            "kk.kllllllllllk...",
            "k...kkllllllkk....",
            "......kkkkkk......"], [
            "............kkkkkkkkkkkk......",
            "kk.......kkkbbbbbbbbbbbbkkk...",
            "kbk....kkbbbbbbwbbbbwbbbbbbk..",
            "kbbk..kbbbbbwbbbbwbbbbbwbbbbk.",
            ".kbbkkbbbbbbbbwbbbbbwbbbbwbbbk",
            "..kbbbbbbbbbbbbbbbbbbbbbbdbbbk",
            "...kbbbbbbbbbbbbbbbbbbbbbbbbbk",
            "..kllllllllllllllllllllllkkklk",
            ".kllkklllllllllklllllllllllllk",
            "kllk..klllllllllkkllllllllllk.",
            "klk....kkllllllllllllllllllk..",
            "kk.......kkkllllllllllllkkk...",
            "............kkkkkkkkkkkk......"]];

    private var _fx as Array<Float> = [];
    private var _fy as Array<Float> = [];
    private var _fs as Array<Float> = []; // speed, the sign is the swim direction
    private var _ft as Array<Number> = []; // type 0..2: small, medium, big
    private var _fh as Array<Boolean> = []; // on the hook
    private var _hx as Float = 0.5;
    private var _hy as Float = 0.0;
    private var _target as Float = 0.5;
    private var _reeling as Boolean = false;
    private var _caught as Number = 0;
    private var _score as Number = 0;
    private var _combo as Number = 1;
    private var _left as Number = FULL;
    private var _t as Number = 0; // frames, for the animations
    private var _pop as Number = 0; // frames left of the "+N" popup
    private var _popVal as Number = 0;
    private var _over as Boolean = false;
    private var _best as Number = 0;
    private var _timer as Timer.Timer?;

    function initialize() {
        View.initialize();
        _best = HighScores.get(HIGH_SCORE_KEY);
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

    function isGameOver() as Boolean {
        return _over;
    }

    function resetGame() as Void {
        _fx = [];
        _fy = [];
        _fs = [];
        _ft = [];
        _fh = [];
        for (var i = 0; i < FISH; i++) {
            _fx.add(0.0);
            _fy.add(0.0);
            _fs.add(0.0);
            _ft.add(0);
            _fh.add(false);
            spawn(i);
            _fx[i] = (Math.rand() % 100) / 100.0; // the first fish start spread out
        }
        _hx = 0.5;
        _target = 0.5;
        _hy = 0.0;
        _reeling = false;
        _caught = 0;
        _score = 0;
        _combo = 1;
        _left = FULL;
        _pop = 0;
        _over = false;
        WatchUi.requestUpdate();
    }

    // A fish enters from a side at the depth of its type.
    private function spawn(i as Number) as Void {
        var t = Math.rand() % 3;
        var right = Math.rand() % 2 == 0;
        _ft[i] = t;
        _fh[i] = false;
        _fx[i] = right ? 1.12 : -0.12;
        _fs[i] = (0.004 + (Math.rand() % 5) * 0.002) * (right ? -1 : 1);
        _fy[i] = 0.12 + t * 0.27 + (Math.rand() % 16) / 100.0;
    }

    function move(dx as Float) as Void {
        setTarget(_target + dx);
    }

    function moveTo(screenX as Number) as Void {
        setTarget(screenX.toFloat() / System.getDeviceSettings().screenWidth);
    }

    private function setTarget(x as Float) as Void {
        _target = x < 0.12 ? 0.12 : (x > 0.88 ? 0.88 : x);
    }

    // START or a tap: pull the hook up early, or play again.
    function reel() as Void {
        if (_over) {
            resetGame();
        } else {
            _reeling = true;
        }
    }

    function onTimerTick() as Void {
        if (_over) {
            return;
        }
        _t++;
        if (_pop > 0) {
            _pop--;
        }
        var d = _target - _hx;
        _hx += d > 0.03 ? 0.03 : (d < -0.03 ? -0.03 : d);
        if (_reeling) {
            // Every fish on the line makes it heavier.
            _hy -= 0.03 - 0.006 * _caught;
            if (_hy <= 0.0) {
                land();
            }
        } else {
            _hy += 0.016;
            if (_hy >= 1.0) {
                _hy = 1.0;
                _reeling = true;
            }
        }
        for (var i = 0; i < FISH; i++) {
            if (_fh[i]) {
                continue;
            }
            var t = _ft[i];
            _fx[i] += _fs[i];
            if (_fx[i] < -0.15 || _fx[i] > 1.15) {
                spawn(i);
            } else if (_caught < 3 && (_fx[i] - _hx).abs() < DX[t] && (_fy[i] - _hy).abs() < DY[t]) {
                _fh[i] = true;
                _caught++;
                _reeling = true;
            }
        }
        _left--;
        if (_left <= 0) {
            _over = true;
            HighScores.submit(HIGH_SCORE_KEY, _score);
            _best = HighScores.get(HIGH_SCORE_KEY);
        }
        WatchUi.requestUpdate();
    }

    // The hook is back at the raft: the fish on it count, and new ones swim in.
    private function land() as Void {
        var sum = 0;
        for (var i = 0; i < FISH; i++) {
            if (_fh[i]) {
                sum += VALUES[_ft[i]];
                spawn(i);
            }
        }
        award(sum);
        _caught = 0;
        _hy = 0.0;
        _reeling = false;
    }

    // Points times the combo, and time back on the bar; an empty cast ends the combo.
    function award(sum as Number) as Void {
        if (sum > 0) {
            _popVal = sum * _combo;
            _score += _popVal;
            _pop = 24;
            _left += sum * 40;
            if (_left > FULL) {
                _left = FULL;
            }
            if (_combo < 9) {
                _combo++;
            }
        } else {
            _combo = 1;
        }
    }

    function score() as Number {
        return _score;
    }

    private function color(a as Char, body as Number, light as Number) as Number {
        if (a == 'k') {
            return 0x5A5A96;
        }
        if (a == 'w') {
            return 0xFFFFFF;
        }
        if (a == 'd') {
            return 0x3C3C5A;
        }
        if (a == 'c') {
            return 0x78C8C8;
        }
        return a == 'b' ? body : light;
    }

    // x, y is the top left, s the screen pixels per art pixel; a run of one
    // colour is one rectangle.
    private function sprite(dc as Dc, rows as Array<String>, x as Number, y as Number, s as Number, flip as Boolean, body as Number, light as Number) as Void {
        for (var r = 0; r < rows.size(); r++) {
            var cs = rows[r].toCharArray();
            var n = cs.size();
            var start = 0;
            for (var c = 1; c <= n; c++) {
                var a = cs[flip ? n - start - 1 : start];
                if (c < n && cs[flip ? n - c - 1 : c] == a) {
                    continue;
                }
                if (a != '.') {
                    dc.setColor(color(a, body, light), Graphics.COLOR_TRANSPARENT);
                    dc.fillRectangle(x + start * s, y + r * s, (c - start) * s, s);
                }
                start = c;
            }
        }
    }

    // Text in the pixel font centred on cx; adv is the glyph advance in font pixels.
    private function txt(dc as Dc, cx as Number, y0 as Number, t as String, s as Number, adv as Number) as Void {
        var cs = t.toCharArray();
        var g = GLYPHS.toCharArray();
        var x0 = cx - (cs.size() * adv - adv + 5) * s / 2;
        dc.setColor(DARK, Graphics.COLOR_TRANSPARENT);
        for (var c = 0; c < cs.size(); c++) {
            var k = FONT.find(cs[c].toString());
            if (k == null) {
                continue;
            }
            for (var r = 0; r < 7; r++) {
                var bits = g[k * 7 + r].toNumber() - 48;
                for (var col = 0; col < 5; col++) {
                    if (((bits >> (4 - col)) & 1) == 1) {
                        dc.fillRectangle(x0 + (c * adv + col) * s, y0 + r * s, s, s);
                    }
                }
            }
        }
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        if (_over) {
            Card.score(dc, "Time's Up", Card.WIN, _score, _best);
            return;
        }
        var p = (w + 60) / 120;
        var top = h * 35 / 100;
        var bottom = h * 92 / 100;
        var water = bottom - top;

        // Sky, horizon, three bands of sea and the sand.
        var bands = [0xE0C8E0, 0xD8D4F0, 0xB8B6E2, 0xA8DCE4, 0xA8A8DC, 0x64B4E0, 0xDCBEDC];
        var edges = [0, h * 12 / 100, h * 33 / 100, top, h * 405 / 1000, h * 545 / 1000, bottom, h];
        for (var i = 0; i < 7; i++) {
            dc.setColor(bands[i], bands[i]);
            dc.fillRectangle(0, edges[i], w, edges[i + 1] - edges[i]);
        }

        // A pixel sun, drifting clouds and a ship on the horizon.
        dc.setColor(0xF0C8B4, Graphics.COLOR_TRANSPARENT);
        for (var j = -7; j < 7; j++) {
            var half = Math.sqrt(49 - (j + 0.5) * (j + 0.5)).toNumber();
            dc.fillRectangle(w * 75 / 100 - half * p, h * 255 / 1000 + j * p, half * 2 * p, p);
        }
        var cloud = [
            "....wwww......",
            "..wwwwwwww.ww.",
            "wwwwwwwwwwwwww",
            "..llllllllll.."];
        sprite(dc, cloud, w - (_t / 4 + w * 30 / 100) % (w + 16 * p), h * 9 / 100, p, false, 0xFFFFFF, 0xECE6F8);
        sprite(dc, cloud, w - (_t / 6 + w * 88 / 100) % (w + 16 * p), h * 20 / 100, p, true, 0xFFFFFF, 0xECE6F8);
        dc.setColor(0x7878B4, Graphics.COLOR_TRANSPARENT);
        var sx = w * 7 / 100;
        var hz = h * 33 / 100;
        dc.fillRectangle(sx, hz - p, 16 * p, p);
        dc.fillRectangle(sx + 2 * p, hz - 2 * p, 11 * p, p);
        dc.fillRectangle(sx + 6 * p, hz - 4 * p, p, 2 * p);

        // Wave crests, sparkles and light shafts.
        dc.setColor(0xA8DCE4, Graphics.COLOR_TRANSPARENT);
        for (var x = -((_t / 2) % (10 * p)); x < w; x += 10 * p) {
            dc.fillRectangle(x, top - p, 4 * p, p);
        }
        dc.setColor(0xE4F6F8, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, top, w, p);
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        for (var k = 0; k < 4; k++) {
            if ((_t / 5 + k) % 4 != 0) {
                dc.fillRectangle(w * (18 + k * 22) / 100, top + (2 + k % 2 * 2) * p, 3 * p, p);
            }
        }
        dc.setColor(0xC8F0F0, Graphics.COLOR_TRANSPARENT);
        for (var k = 0; k < 4; k++) {
            var x0 = (k * w / 4 + _t / 6) % w;
            for (var j = 0; j < 6; j++) {
                dc.fillRectangle(x0 + j * p * 3 / 2, h * 405 / 1000 + (j * 4 + 1) * p, p, 3 * p);
            }
        }

        // Seabed: sand bumps, rocks, a chest with bubbles, swaying weed.
        dc.setColor(0xDCBEDC, Graphics.COLOR_TRANSPARENT);
        for (var x = w / 20; x < w; x += w / 5) {
            dc.fillRectangle(x, bottom - p, 7 * p, p);
        }
        dc.setColor(0xC8A8C8, Graphics.COLOR_TRANSPARENT);
        for (var x = w / 9; x < w; x += w / 6) {
            dc.fillRectangle(x, bottom + 3 * p + x % 3 * p, p, p);
        }
        var rock = [
            "..kkkk...",
            ".kllbbbk.",
            "kbbbbbbbk",
            "kkkkkkkkk"];
        sprite(dc, rock, w * 17 / 100, bottom - 4 * p, p, false, 0x9696C8, 0xC8C8F0);
        sprite(dc, rock, w * 74 / 100, bottom - 4 * p, p, true, 0x9696C8, 0xC8C8F0);
        var chx = w * 40 / 100;
        sprite(dc, [
            ".kkkkkkkkkk.",
            "kllllllllllk",
            "kkkkkwwkkkkk",
            "kbbbbwwbbbbk",
            "kbbbbbbbbbbk",
            "kkkkkkkkkkkk"], chx, bottom - 6 * p, p, false, 0xB4A0D2, 0xF0F0FF);
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        for (var k = 0; k < 3; k++) {
            var by = bottom - 6 * p - (_t * p / 2 + k * water / 3) % (water - 6 * p);
            dc.fillRectangle(chx + 5 * p + (by / (4 * p)) % 2 * p, by, p * (k == 1 ? 2 : 1), p * (k == 1 ? 2 : 1));
        }
        dc.setColor(0xC8F0F0, Graphics.COLOR_TRANSPARENT);
        var weeds = [12, 30, 56, 64, 86];
        for (var k = 0; k < 5; k++) {
            var x = w * weeds[k] / 100;
            var sway = (_t / 8 + k) % 2 * p;
            dc.fillRectangle(x, bottom - 3 * p, p, 3 * p);
            dc.fillRectangle(x + sway, bottom - 6 * p, p, 3 * p);
            dc.fillRectangle(x + 2 * p, bottom - 2 * p, p, 2 * p);
        }

        // Line and hook, the fish (caught ones wriggle on the hook), then the raft.
        var bx = (_hx * w).toNumber();
        var hy = top + (_hy * water).toNumber();
        dc.setColor(0xF0F0FF, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(bx, top + 2 * p, p > 1 ? p / 2 : 1, hy - top - 2 * p);
        sprite(dc, [
            "..l",
            "l.l",
            ".l."], bx - 2 * p, hy, p, false, 0xF0F0FF, 0xF0F0FF);
        var stack = hy + 3 * p;
        for (var i = 0; i < FISH; i++) {
            var t = _ft[i];
            var rows = SPRITES[t] as Array<String>;
            var sw = rows[0].length() * p;
            var sh = rows.size() * p;
            if (_fh[i]) {
                sprite(dc, rows, bx - sw / 2, stack, p, (_t / 4) % 2 == 0, BODY[t], BELLY[t]);
                stack += sh;
            } else {
                sprite(dc, rows, (_fx[i] * w).toNumber() - sw / 2, top + (_fy[i] * water).toNumber() - sh / 2, p, _fs[i] < 0, BODY[t], BELLY[t]);
            }
        }
        sprite(dc, [
            ".........kkkkkk.........",
            ".........kcccck.........",
            ".........kcdcck.........",
            ".........kcccck.........",
            "kkkkkkkkkkkkkkkkkkkkkkkk",
            "kllllllllllllllllllllllk",
            "kbbbbkbbbbbbkbbbbbbkbbbk",
            ".kbbbbbbbbbbbbbbbbbbbbk.",
            "..kkkkkkkkkkkkkkkkkkkk.."], bx - 15 * p, top - 7 * p, p, false, 0xC87878, 0xE8B4B4);
        if (_pop > 0) {
            var ps = p * 2 / 3 < 1 ? 1 : p * 2 / 3;
            txt(dc, bx - 10 * p, top + 8 * p - (24 - _pop) * p / 3, "+" + _popVal, ps, 6);
        }

        // Combo, score, and the time bar.
        var s1 = p * 2 / 3 < 1 ? 1 : p * 2 / 3;
        txt(dc, w / 2, h * 85 / 1000 - 7 * s1 / 2, _combo.toString(), s1, 6);
        txt(dc, w / 2, h * 17 / 100 - 7 * p / 2, _score.toString(), p, 8);
        var s3 = p / 2 < 1 ? 1 : p / 2;
        txt(dc, w / 2, h * 228 / 1000 - 7 * s3 / 2, "COMBO X", s3, 6);
        var bw = w * 30 / 100;
        var bh = p * 3 / 2 < 3 ? 3 : p * 3 / 2;
        var bx0 = (w - bw) / 2;
        var by0 = h * 258 / 1000;
        dc.setColor(DARK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(bx0 - 1, by0 - 1, bw + 2, bh + 2);
        dc.setColor(0xF0F0FF, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(bx0, by0, bw, bh);
        dc.setColor(_left < FULL / 4 && (_t / 4) % 2 == 0 ? 0xE8A0B4 : 0x8CC8E6, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(bx0, by0, bw * _left / FULL, bh);
    }
}
