import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Lang;

(:bigGames :extendedCode)
class BlackjackView extends WatchUi.View {

    private const CHIPS_KEY = "blackjack_chips";
    private const BEST_KEY = "blackjack_best";
    private const BETTING = 0;
    private const PLAYING = 1;
    private const DONE = 2;

    private var _width as Number = 0;
    private var _height as Number = 0;
    private var _phase as Number = 0;
    private var _chips as Number;
    private var _bet as Number = 10;
    private var _deck as Array<Number> = [];
    private var _player as Array<Number> = [];
    private var _dealer as Array<Number> = [];
    private var _result as String = "";

    function initialize() {
        View.initialize();
        _chips = HighScores.get(CHIPS_KEY);
        if (_chips <= 0) {
            _chips = 100;
        }
    }

    function onLayout(dc as Dc) as Void {
        _width = dc.getWidth();
        _height = dc.getHeight();
    }

    function resetGame() as Void {
        _chips = 100;
        _bet = 10;
        _phase = BETTING;
        HighScores.save(CHIPS_KEY, _chips);
        WatchUi.requestUpdate();
    }

    // dir: 0 = ENTER, 1 = UP, -1 = DOWN.
    function press(dir as Number) as Void {
        if (_phase == BETTING) {
            if (dir == 0) {
                deal();
            } else {
                changeBet(dir * 10);
            }
        } else if (_phase == PLAYING) {
            if (dir < 0) {
                stand();
            } else {
                hit();
            }
        } else {
            _phase = BETTING;
        }
        WatchUi.requestUpdate();
    }

    // Left / middle / right of the screen: lower, deal, raise; while playing, hit or stand.
    function handleTap(x as Number) as Void {
        if (_phase == PLAYING) {
            press(x < _width / 2 ? 1 : -1);
        } else if (_phase == BETTING && x < _width / 3) {
            press(-1);
        } else if (_phase == BETTING && x > _width * 2 / 3) {
            press(1);
        } else {
            press(0);
        }
    }

    private function changeBet(delta as Number) as Void {
        _bet += delta;
        if (_bet > _chips) {
            _bet = _chips;
        }
        if (_bet < 10) {
            _bet = 10;
        }
    }

    private function draw() as Number {
        var card = _deck[_deck.size() - 1];
        _deck = _deck.slice(0, _deck.size() - 1) as Array<Number>;
        return card;
    }

    function handValue(hand as Array<Number>) as Number {
        var sum = 0;
        var ace = false;
        for (var i = 0; i < hand.size(); i++) {
            var rank = hand[i] % 13;
            sum += rank < 9 ? rank + 1 : 10;
            ace = ace || rank == 0;
        }
        return (ace && sum <= 11) ? sum + 10 : sum;
    }

    private function deal() as Void {
        if (_bet > _chips) {
            _bet = _chips;
        }
        _deck = Cards.shuffled();
        _player = [draw(), draw()] as Array<Number>;
        _dealer = [draw(), draw()] as Array<Number>;
        _phase = PLAYING;
        if (handValue(_player) == 21) {
            if (handValue(_dealer) == 21) {
                finish(0, "Push");
            } else {
                finish(_bet * 3 / 2, "Blackjack!");
            }
        }
    }

    private function hit() as Void {
        _player.add(draw());
        var v = handValue(_player);
        if (v > 21) {
            finish(-_bet, "Bust!");
        } else if (v == 21) {
            stand();
        }
    }

    private function stand() as Void {
        while (handValue(_dealer) < 17) {
            _dealer.add(draw());
        }
        var mine = handValue(_player);
        var theirs = handValue(_dealer);
        if (theirs > 21 || mine > theirs) {
            finish(_bet, "You win!");
        } else if (mine < theirs) {
            finish(-_bet, "You lose");
        } else {
            finish(0, "Push");
        }
    }

    private function finish(delta as Number, text as String) as Void {
        _chips += delta;
        _result = text;
        _phase = DONE;
        if (_chips <= 0) {
            _chips = 100;
            _result = "Broke! +100";
        }
        HighScores.save(CHIPS_KEY, _chips);
        HighScores.submit(BEST_KEY, _chips);
    }

    private function drawHand(dc as Dc, hand as Array<Number>, y as Number, hideSecond as Boolean) as Void {
        var w = _width / 8;
        var h = w * 7 / 5;
        var step = w + 3;
        if (step * hand.size() > _width * 3 / 4) {
            step = _width * 3 / 4 / hand.size();
        }
        var x = (_width - step * (hand.size() - 1) - w) / 2;
        for (var i = 0; i < hand.size(); i++) {
            if (hideSecond && i == 1) {
                Cards.drawBack(dc, x + i * step, y, w, h);
            } else {
                Cards.draw(dc, x + i * step, y, w, h, hand[i]);
            }
        }
    }

    function onUpdate(dc as Dc) as Void {
        Gfx.bg(dc, 0x005500, 0x00AA00);
        var cx = _width / 2;
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);

        if (_phase == BETTING) {
            TextStack.draw(dc, cx, _height * 2 / 5, ["Chips " + _chips, "Bet " + _bet, "Best " + HighScores.get(BEST_KEY)],
                [Graphics.FONT_SMALL, Graphics.FONT_MEDIUM, Graphics.FONT_XTINY], 4);
            Gfx.plate(dc, _width / 6, _height * 3 / 4, Graphics.FONT_MEDIUM, "-", Graphics.COLOR_WHITE);
            Gfx.plate(dc, cx, _height * 3 / 4, Graphics.FONT_SMALL, "DEAL", Graphics.COLOR_YELLOW);
            Gfx.plate(dc, _width * 5 / 6, _height * 3 / 4, Graphics.FONT_MEDIUM, "+", Graphics.COLOR_WHITE);
            return;
        }

        var playing = _phase == PLAYING;
        dc.drawText(cx, _height / 10, Graphics.FONT_XTINY, playing ? "Dealer" : "Dealer " + handValue(_dealer), center);
        drawHand(dc, _dealer, _height * 17 / 100, playing);
        drawHand(dc, _player, _height * 52 / 100, false);
        dc.setColor(Graphics.COLOR_YELLOW, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, _height * 44 / 100, Graphics.FONT_XTINY, playing ? "You " + handValue(_player) : _result + "  " + handValue(_player), center);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        if (playing) {
            Gfx.plate(dc, _width * 3 / 10, _height * 83 / 100, Graphics.FONT_SMALL, "HIT", Graphics.COLOR_GREEN);
            Gfx.plate(dc, _width * 7 / 10, _height * 83 / 100, Graphics.FONT_SMALL, "STAND", Graphics.COLOR_RED);
        } else {
            dc.drawText(cx, _height * 85 / 100, Graphics.FONT_XTINY, "Chips " + _chips, center);
        }
    }

}
