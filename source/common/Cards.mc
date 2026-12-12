import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// Playing cards shared by Blackjack and Solitaire. A card is 0..51:
// rank = card % 13 (0 = ace), suit = card / 13 (spade, heart, diamond, club).
(:bigGames :extendedCode)
module Cards {

    const RANKS = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"];

    function isRed(card as Number) as Boolean {
        var suit = card / 13;
        return suit == 1 || suit == 2;
    }

    function shuffled() as Array<Number> {
        var deck = [] as Array<Number>;
        for (var i = 0; i < 52; i++) {
            deck.add(i);
        }
        for (var i = 51; i > 0; i--) {
            var j = Math.rand() % (i + 1);
            var tmp = deck[i];
            deck[i] = deck[j];
            deck[j] = tmp;
        }
        return deck;
    }

    function drawBack(dc as Graphics.Dc, x as Number, y as Number, w as Number, h as Number) as Void {
        dc.setColor(Graphics.COLOR_DK_BLUE, Graphics.COLOR_DK_BLUE);
        dc.fillRoundedRectangle(x, y, w, h, 3);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(x, y, w, h, 3);
    }

    // Rank and suit sit in the top strip so they stay readable in a stacked column.
    function draw(dc as Graphics.Dc, x as Number, y as Number, w as Number, h as Number, card as Number) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_WHITE);
        dc.fillRoundedRectangle(x, y, w, h, 3);
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(x, y, w, h, 3);
        dc.setColor(isRed(card) ? Graphics.COLOR_RED : Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + 2, y - 2, Graphics.FONT_XTINY, RANKS[card % 13], Graphics.TEXT_JUSTIFY_LEFT);
        var s = w / 7 + 1;
        drawSuit(dc, x + w - s - 2, y + s + 3, s, card / 13);
        drawSuit(dc, x + w / 2, y + h * 2 / 3, w / 4, card / 13);
    }

    // Suit symbol centered at cx,cy, roughly 2*s wide, in the current color.
    function drawSuit(dc as Graphics.Dc, cx as Number, cy as Number, s as Number, suit as Number) as Void {
        var h = s / 2 + 1;
        if (suit == 1) {
            dc.fillCircle(cx - h + 1, cy - h / 2, h);
            dc.fillCircle(cx + h - 1, cy - h / 2, h);
            dc.fillPolygon([[cx - s, cy], [cx + s, cy], [cx, cy + s]]);
        } else if (suit == 2) {
            dc.fillPolygon([[cx, cy - s], [cx + s, cy], [cx, cy + s], [cx - s, cy]]);
        } else if (suit == 0) {
            dc.fillCircle(cx - h + 1, cy + h / 2, h);
            dc.fillCircle(cx + h - 1, cy + h / 2, h);
            dc.fillPolygon([[cx - s, cy], [cx + s, cy], [cx, cy - s]]);
            dc.fillPolygon([[cx, cy], [cx + h, cy + s + 1], [cx - h, cy + s + 1]]);
        } else {
            dc.fillCircle(cx, cy - h, h);
            dc.fillCircle(cx - h, cy + 1, h);
            dc.fillCircle(cx + h, cy + 1, h);
            dc.fillPolygon([[cx, cy], [cx + h, cy + s + 1], [cx - h, cy + s + 1]]);
        }
    }
}
