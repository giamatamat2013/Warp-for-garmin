import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Lang;

// Klondike. Piles: 0 stock, 1 waste, 2..5 foundations (one per suit), 6..12 columns.
// Pick a pile, then a destination; picking the same pile again sends its top card
// to the foundation.
(:bigGames :extendedCode)
class SolitaireView extends WatchUi.View {

    private const WINS_KEY = "solitaire_wins";

    private var _width as Number = 0;
    private var _height as Number = 0;
    private var _left as Number = 0;
    private var _topY as Number = 0;
    private var _colY as Number = 0;
    private var _cardW as Number = 0;
    private var _cardH as Number = 0;

    private var _piles as Array<Array<Number> > = [];
    private var _down as Array<Number> = []; // face-down cards per column
    private var _cursor as Number = 0;
    private var _picked as Number = -1;
    private var _drawCount as Number = 1;
    private var _won as Boolean = false;

    function initialize() {
        View.initialize();
        deal();
    }

    function onLayout(dc as Dc) as Void {
        _width = dc.getWidth();
        _height = dc.getHeight();
        var round = BoardMetrics.isRoundScreen();
        _cardW = (round ? _width * 77 / 100 : _width - 4) / 7;
        _cardH = _cardW * 3 / 2;
        _left = (_width - _cardW * 7) / 2;
        _topY = _height * (round ? 15 : 9) / 100;
        _colY = _topY + _cardH + 4;
    }

    private function deal() as Void {
        var deck = Cards.shuffled();
        _piles = [] as Array<Array<Number> >;
        for (var i = 0; i < 13; i++) {
            _piles.add([] as Array<Number>);
        }
        _down = [0, 1, 2, 3, 4, 5, 6];
        var n = 0;
        for (var col = 0; col < 7; col++) {
            for (var i = 0; i <= col; i++) {
                _piles[6 + col].add(deck[n]);
                n++;
            }
        }
        while (n < 52) {
            _piles[0].add(deck[n]);
            n++;
        }
        _cursor = 0;
        _picked = -1;
        _won = false;
    }

    function resetGame() as Void {
        deal();
        WatchUi.requestUpdate();
    }

    function setDrawCount(count as Number) as Void {
        _drawCount = count;
        resetGame();
    }

    function stepCursor(delta as Number) as Void {
        _cursor = (_cursor + delta + 13) % 13;
        WatchUi.requestUpdate();
    }

    function handleTap(x as Number, y as Number) as Void {
        var col = (x - _left) / _cardW;
        if (x < _left || col > 6) {
            return;
        }
        if (y >= _colY) {
            _cursor = 6 + col;
        } else if (col < 2) {
            _cursor = col;
        } else if (col >= 3) {
            _cursor = col - 1;
        } else {
            return;
        }
        pressCursor();
    }

    function pressCursor() as Void {
        if (_won) {
            resetGame();
            return;
        }
        var pile = _cursor;
        if (pile == 0) {
            drawStock();
            _picked = -1;
        } else if (_picked < 0) {
            if (_piles[pile].size() > 0) {
                _picked = pile;
            }
        } else if (_picked == pile) {
            var n = _piles[pile].size();
            if (n > 0) {
                move(pile, 2 + _piles[pile][n - 1] / 13);
            }
            _picked = -1;
        } else {
            move(_picked, pile);
            _picked = -1;
        }
        WatchUi.requestUpdate();
    }

    private function drawStock() as Void {
        if (_piles[0].size() == 0) {
            _piles[0] = _piles[1].reverse();
            _piles[1] = [] as Array<Number>;
            return;
        }
        for (var i = 0; i < _drawCount && _piles[0].size() > 0; i++) {
            var n = _piles[0].size();
            _piles[1].add(_piles[0][n - 1]);
            _piles[0] = _piles[0].slice(0, n - 1) as Array<Number>;
        }
    }

    // Whether card may be placed on pile dst.
    private function fits(card as Number, dst as Number) as Boolean {
        var pile = _piles[dst];
        var rank = card % 13;
        if (dst >= 2 && dst <= 5) {
            return card / 13 == dst - 2 && rank == pile.size();
        }
        if (dst < 6) {
            return false;
        }
        if (pile.size() == 0) {
            return rank == 12;
        }
        var top = pile[pile.size() - 1];
        return Cards.isRed(top) != Cards.isRed(card) && top % 13 == rank + 1;
    }

    // Moves the top card, or between columns the face-up run that fits.
    private function move(src as Number, dst as Number) as Void {
        var from = _piles[src];
        var n = from.size();
        if (n == 0) {
            return;
        }
        var start = n - 1;
        if (src >= 6 && dst >= 6) {
            start = _down[src - 6];
            while (start < n && !fits(from[start], dst)) {
                start++;
            }
        }
        if (start >= n || !fits(from[start], dst)) {
            return;
        }
        for (var i = start; i < n; i++) {
            _piles[dst].add(from[i]);
        }
        _piles[src] = from.slice(0, start) as Array<Number>;
        if (src >= 6 && start > 0 && _down[src - 6] >= start) {
            _down[src - 6] = start - 1;
        }
        if (_piles[2].size() + _piles[3].size() + _piles[4].size() + _piles[5].size() == 52) {
            _won = true;
            HighScores.save(WINS_KEY, HighScores.get(WINS_KEY) + 1);
        }
    }

    private function frame(dc as Dc, pile as Number, x as Number, y as Number, h as Number) as Void {
        if (pile == _picked || pile == _cursor) {
            var r = _cardW / 8 + 1;
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(5);
            dc.drawRoundedRectangle(x, y, _cardW - 1, h, r);
            dc.setColor(pile == _cursor ? Graphics.COLOR_YELLOW : Graphics.COLOR_PINK, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(3);
            dc.drawRoundedRectangle(x, y, _cardW - 1, h, r);
            dc.setPenWidth(1);
        }
    }

    // Felt lit from the middle; round screens also get a wooden rim.
    private function drawTable(dc as Dc) as Void {
        dc.setColor(0x005500, 0x005500);
        dc.clear();
        dc.setColor(0x08602A, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(_width / 2, _height / 2, _width * 2 / 5);
        dc.setColor(0x107034, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(_width / 2, _height / 2, _width / 4);
        if (!Xmas.scene(dc) && BoardMetrics.isRoundScreen()) {
            var rim = _width / 40 + 1;
            dc.setPenWidth(rim);
            dc.setColor(0x552200, Graphics.COLOR_TRANSPARENT);
            dc.drawCircle(_width / 2, _height / 2, _width / 2 - rim / 2);
            dc.setPenWidth(2);
            dc.setColor(0xFFAA00, Graphics.COLOR_TRANSPARENT);
            dc.drawCircle(_width / 2, _height / 2, _width / 2 - rim);
            dc.setPenWidth(1);
        }
    }

    function onUpdate(dc as Dc) as Void {
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        drawTable(dc);
        var w = _cardW - 1;

        for (var p = 0; p < 6; p++) {
            var x = _left + (p < 2 ? p : p + 1) * _cardW;
            var n = _piles[p].size();
            if (n == 0) {
                dc.setColor(0x55AA55, Graphics.COLOR_TRANSPARENT);
                dc.drawRoundedRectangle(x, _topY, w, _cardH, w / 8 + 1);
                if (p >= 2) {
                    Cards.drawSuit(dc, x + w / 2, _topY + _cardH / 2, w / 4, p - 2);
                }
            } else if (p == 0) {
                Cards.drawBack(dc, x, _topY, w, _cardH);
            } else {
                Cards.draw(dc, x, _topY, w, _cardH, _piles[p][n - 1]);
            }
            frame(dc, p, x, _topY, _cardH);
        }

        var bottom = _height * 92 / 100;
        var fontStep = dc.getFontHeight(Graphics.FONT_XTINY) * 4 / 5;
        var backStep = _cardH / 8;
        for (var col = 0; col < 7; col++) {
            var pile = _piles[6 + col];
            var x = _left + col * _cardW;
            var y = _colY;
            var down = _down[col];
            var ups = pile.size() - down;
            var step = fontStep;
            var room = bottom - _colY - _cardH - down * backStep;
            if (ups > 1 && step * (ups - 1) > room) {
                step = room / (ups - 1);
            }
            var lastY = y;
            for (var i = 0; i < pile.size(); i++) {
                lastY = y;
                if (i < down) {
                    Cards.drawBack(dc, x, y, w, _cardH);
                    y += backStep;
                } else {
                    Cards.draw(dc, x, y, w, _cardH, pile[i]);
                    y += step;
                }
            }
            frame(dc, 6 + col, x, _colY, lastY - _colY + _cardH);
        }

        if (_won) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.fillRoundedRectangle(_width / 8, _height * 2 / 5, _width * 3 / 4, _height / 4, 8);
            dc.setColor(Graphics.COLOR_YELLOW, Graphics.COLOR_TRANSPARENT);
            TextStack.draw(dc, _width / 2, _height * 21 / 40, ["You won!", "Wins: " + HighScores.get(WINS_KEY)],
                [Graphics.FONT_SMALL, Graphics.FONT_XTINY], 2);
        }
    }

}
