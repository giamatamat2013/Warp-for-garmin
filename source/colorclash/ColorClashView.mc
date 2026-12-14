import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Timer;
import Toybox.Lang;
import Toybox.Math;

// Match the color or the number; first to empty their hand wins. A card is
// color * 16 + value (10 = skip, 11 = +2), or WILD. The deck never runs out.
(:bigGames :extendedCode)
class ColorClashView extends WatchUi.View {

    private const WINS_KEY = "colorclash_wins";
    private const WILD = 64;
    private const COLORS = [Graphics.COLOR_ORANGE, Graphics.COLOR_PURPLE, Graphics.COLOR_GREEN, Graphics.COLOR_BLUE];
    private const VISIBLE = 5;

    private var _width as Number = 0;
    private var _height as Number = 0;
    private var _mine as Array<Number> = [];
    private var _cpu as Array<Number> = [];
    private var _top as Number = 0;
    private var _color as Number = 0;
    private var _cursor as Number = 0; // _mine.size() is the DRAW button
    private var _myTurn as Boolean = true;
    private var _choosing as Boolean = false;
    private var _pick as Number = 0;
    private var _winner as String? = null;
    private var _timer as Timer.Timer?;

    function initialize() {
        View.initialize();
        deal();
    }

    function onLayout(dc as Dc) as Void {
        _width = dc.getWidth();
        _height = dc.getHeight();
    }

    function onShow() as Void {
        _timer = new Timer.Timer();
        _timer.start(method(:onTimerTick), 900, true);
    }

    function onHide() as Void {
        if (_timer != null) {
            _timer.stop();
            _timer = null;
        }
    }

    function resetGame() as Void {
        deal();
        WatchUi.requestUpdate();
    }

    private function randomCard() as Number {
        if (Math.rand() % 13 == 0) {
            return WILD;
        }
        return (Math.rand() % 4) * 16 + Math.rand() % 12;
    }

    private function deal() as Void {
        _mine = [] as Array<Number>;
        _cpu = [] as Array<Number>;
        for (var i = 0; i < 7; i++) {
            _mine.add(randomCard());
            _cpu.add(randomCard());
        }
        _color = Math.rand() % 4;
        _top = _color * 16 + Math.rand() % 10;
        _cursor = 0;
        _myTurn = true;
        _choosing = false;
        _winner = null;
    }

    private function playable(card as Number) as Boolean {
        return card == WILD || card / 16 == _color || (_top != WILD && card % 16 == _top % 16);
    }

    function stepCursor(delta as Number) as Void {
        if (_choosing) {
            _pick = (_pick + delta + 4) % 4;
        } else {
            var n = _mine.size() + 1;
            _cursor = (_cursor + delta + n) % n;
        }
        WatchUi.requestUpdate();
    }

    function pressCursor() as Void {
        if (_winner != null) {
            resetGame();
            return;
        }
        if (_choosing) {
            _choosing = false;
            _color = _pick;
            _myTurn = false;
        } else if (!_myTurn) {
            return;
        } else if (_cursor >= _mine.size()) {
            var card = randomCard();
            _mine.add(card);
            _myTurn = playable(card);
            _cursor = _myTurn ? _mine.size() - 1 : _mine.size();
        } else if (playable(_mine[_cursor])) {
            var card = _mine[_cursor];
            _mine = without(_mine, _cursor);
            play(card, true);
        }
        WatchUi.requestUpdate();
    }

    function handleTap(x as Number, y as Number) as Void {
        if (_winner != null) {
            resetGame();
        } else if (_choosing) {
            var w = cardWidth();
            var c = (x - (_width - w * 4) / 2) / w;
            if (c >= 0 && c < 4) {
                _pick = c;
                pressCursor();
            }
        } else if (y > _height * 11 / 20) {
            var w = cardWidth();
            var left = (_width - w * VISIBLE) / 2;
            var i = (x - left) / w + firstVisible();
            if (x >= left && i < _mine.size()) {
                _cursor = i;
                pressCursor();
            }
        } else if (x < _width * 2 / 5) {
            _cursor = _mine.size();
            pressCursor();
        }
    }

    private function cardWidth() as Number {
        return _width * 3 / 4 / VISIBLE;
    }

    private function without(hand as Array<Number>, index as Number) as Array<Number> {
        var rest = hand.slice(0, index) as Array<Number>;
        rest.addAll(hand.slice(index + 1, null));
        return rest;
    }

    private function play(card as Number, mine as Boolean) as Void {
        _top = card;
        if ((mine ? _mine : _cpu).size() == 0) {
            _winner = mine ? "You win!" : "Watch wins";
            if (mine) {
                HighScores.save(WINS_KEY, HighScores.get(WINS_KEY) + 1);
            }
        }
        if (card == WILD) {
            if (mine) {
                _choosing = _winner == null;
                _pick = 0;
            } else {
                _color = favoriteColor();
                _myTurn = true;
            }
            return;
        }
        _color = card / 16;
        var value = card % 16;
        if (value == 11) {
            var other = mine ? _cpu : _mine;
            other.add(randomCard());
            other.add(randomCard());
        }
        // Skip and +2 keep the turn (two players).
        _myTurn = (value >= 10) ? mine : !mine;
    }

    private function favoriteColor() as Number {
        var count = [0, 0, 0, 0];
        for (var i = 0; i < _cpu.size(); i++) {
            if (_cpu[i] != WILD) {
                count[_cpu[i] / 16]++;
            }
        }
        var best = 0;
        for (var c = 1; c < 4; c++) {
            if (count[c] > count[best]) {
                best = c;
            }
        }
        return best;
    }

    // The watch plays one card (or draws) per tick.
    function onTimerTick() as Void {
        if (_myTurn || _choosing || _winner != null) {
            return;
        }
        var chosen = -1;
        for (var i = 0; i < _cpu.size(); i++) {
            // Keep wilds for when nothing else fits.
            if (playable(_cpu[i]) && (chosen < 0 || _cpu[chosen] == WILD)) {
                chosen = i;
            }
        }
        if (chosen < 0) {
            var card = randomCard();
            _cpu.add(card);
            _myTurn = !playable(card);
        } else {
            var card = _cpu[chosen];
            _cpu = without(_cpu, chosen);
            play(card, false);
        }
        WatchUi.requestUpdate();
    }

    private function firstVisible() as Number {
        var first = _cursor - VISIBLE / 2;
        if (first > _mine.size() - VISIBLE) {
            first = _mine.size() - VISIBLE;
        }
        return first < 0 ? 0 : first;
    }

    private function drawCard(dc as Dc, x as Number, y as Number, w as Number, h as Number, card as Number) as Void {
        var cx = x + w / 2;
        var cy = y + h / 2;
        var s = w / 6 + 1;
        if (card == WILD) {
            Gfx.tile(dc, x, y, w, h, 0xFFFFFF, 0xFFFFFF, 0x555555);
            for (var c = 0; c < 4; c++) {
                dc.setColor(COLORS[c], COLORS[c]);
                dc.fillCircle(cx + (c % 2 == 0 ? -s : s), cy + (c < 2 ? -s : s), s);
            }
            return;
        }
        var color = card / 16;
        Gfx.tile(dc, x, y, w, h, COLORS[color], 0xFFFFFF, 0x000000);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var value = card % 16;
        var text = value == 10 ? "X" : (value == 11 ? "+2" : value.toString());
        dc.drawText(cx, y + h / 3, Graphics.FONT_SMALL, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        // A shape per color, so colors are not the only clue.
        var by = y + h * 3 / 4;
        if (color == 0) {
            dc.fillCircle(cx, by, s);
        } else if (color == 1) {
            dc.fillRectangle(cx - s, by - s, s * 2, s * 2);
        } else if (color == 2) {
            dc.fillPolygon([[cx, by - s], [cx + s, by + s], [cx - s, by + s]]);
        } else {
            dc.fillPolygon([[cx, by - s - 1], [cx + s + 1, by], [cx, by + s + 1], [cx - s - 1, by]]);
        }
    }

    function onUpdate(dc as Dc) as Void {
        Gfx.bg(dc, 0x000055, 0x0000AA);
        var cx = _width / 2;
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var w = cardWidth();
        var h = w * 3 / 2;

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var status = _winner != null ? _winner as String : (_choosing ? "Pick a color" : (_myTurn ? "Your turn" : "..."));
        TextStack.draw(dc, cx, _height * 13 / 100, ["Watch: " + _cpu.size(), status], [Graphics.FONT_XTINY, Graphics.FONT_XTINY], 0);

        var big = w * 5 / 4;
        drawCard(dc, cx - big / 2, _height * 25 / 100, big, big * 7 / 5, _top);
        Gfx.orb(dc, cx + big, _height * 38 / 100, w / 3, COLORS[_color], 0xFFFFFF, 0x555555);

        var dx = _width / 5;
        var dy = _height * 38 / 100;
        Gfx.tile(dc, dx - w * 3 / 4, dy - h / 3, w * 3 / 2, h * 2 / 3, 0x555555, 0xAAAAAA, 0x000000);
        dc.setColor(_cursor >= _mine.size() ? Graphics.COLOR_YELLOW : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        Xmas.draw(dc, :gift, dx - w * 3 / 4, dy - h / 3, w * 3 / 2, h * 2 / 3);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dx, dy, Graphics.FONT_XTINY, "DRAW", center);

        var y = _height * 60 / 100;
        if (_choosing) {
            for (var c = 0; c < 4; c++) {
                var x = (_width - w * 4) / 2 + c * w;
                dc.setColor(COLORS[c], COLORS[c]);
                dc.fillRoundedRectangle(x + 2, y, w - 4, h, 4);
                if (c == _pick) {
                    dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
                    dc.drawRoundedRectangle(x, y - 2, w, h + 4, 4);
                }
            }
            return;
        }
        var first = firstVisible();
        var left = (_width - w * VISIBLE) / 2;
        for (var i = first; i < _mine.size() && i < first + VISIBLE; i++) {
            var x = left + (i - first) * w;
            var lift = i == _cursor ? h / 8 : 0;
            drawCard(dc, x + 1, y - lift, w - 2, h, _mine[i]);
            if (i == _cursor) {
                dc.setColor(Graphics.COLOR_YELLOW, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(3);
                dc.drawRoundedRectangle(x, y - lift, w, h, 4);
                dc.setPenWidth(1);
            }
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        if (first > 0) {
            dc.drawText(left - 8, y + h / 2, Graphics.FONT_XTINY, "<", center);
        }
        if (first + VISIBLE < _mine.size()) {
            dc.drawText(left + w * VISIBLE + 8, y + h / 2, Graphics.FONT_XTINY, ">", center);
        }

        var winner = _winner;
        if (winner != null) {
            Card.draw(dc, winner, winner.equals("You win!") ? Card.WIN : Card.LOSE, null, null);
        }
    }

}
