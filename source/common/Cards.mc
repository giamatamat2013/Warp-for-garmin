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

    // Navy back with a gold frame and a nested diamond.
    function drawBack(dc as Graphics.Dc, x as Number, y as Number, w as Number, h as Number) as Void {
        var r = w / 8 + 1;
        drawBase(dc, x, y, w, h, r, Xmas.color(0x0000AA, 0xAA0000));
        if (Xmas.draw(dc, :tree, x + w / 6, y + h / 4, w * 2 / 3, h / 2)) {
            return;
        }
        dc.setColor(0xFFAA00, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(x + 2, y + 2, w - 4, h - 4, r);
        var cx = x + w / 2;
        var cy = y + h / 2;
        drawSuit(dc, cx, cy, w / 3, 2);
        dc.setColor(0x0000AA, Graphics.COLOR_TRANSPARENT);
        drawSuit(dc, cx, cy, w / 5, 2);
        dc.setColor(0x55AAFF, Graphics.COLOR_TRANSPARENT);
        drawSuit(dc, cx, cy, w / 11 + 1, 2);
    }

    // Rank and suit sit in the top strip so they stay readable in a stacked column.
    function draw(dc as Graphics.Dc, x as Number, y as Number, w as Number, h as Number, card as Number) as Void {
        var rank = card % 13;
        var suit = card / 13;
        var color = isRed(card) ? 0xAA0000 : 0x000000;
        drawBase(dc, x, y, w, h, w / 8 + 1, 0xFFFFFF);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + 2, y - 2, Graphics.FONT_XTINY, RANKS[rank], Graphics.TEXT_JUSTIFY_LEFT);
        var s = (rank == 9 ? w / 10 : w / 7) + 1;
        drawSuit(dc, x + w - s - 2, y + s + 3, s, suit);
        if (rank >= 10) {
            drawCourt(dc, x + 2, y + h / 2, w - 4, h / 2 - 2, rank, color);
            Xmas.draw(dc, :hat, x + w / 4, y + h / 2 - h / 8, w / 2, h / 4);
        } else {
            drawSuit(dc, x + w / 2, y + h * 2 / 3, rank == 0 ? w * 3 / 10 : w / 4, suit);
        }
    }

    // Card body with a dark edge above and left, which separates stacked cards.
    function drawBase(dc as Graphics.Dc, x as Number, y as Number, w as Number, h as Number, r as Number, color as Number) as Void {
        dc.setColor(0x000000, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x - 1, y - 1, w + 1, h + 1, r);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x, y, w, h, r);
    }

    // Court cards: a colored panel with a gold crown. The queen's has jewels, the
    // king's is also taller.
    function drawCourt(dc as Graphics.Dc, x as Number, y as Number, w as Number, h as Number, rank as Number, color as Number) as Void {
        dc.setColor(color == 0x000000 ? 0x0000AA : color, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x, y, w, h, 3);
        var left = x + w / 6;
        var right = x + w - w / 6;
        var mid = x + w / 2;
        var base = y + h * 3 / 4;
        var tip = y + (rank == 12 ? h / 8 : h / 4);
        var dip = y + h / 2;
        dc.setColor(0xFFAA00, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([[left, base], [left, tip], [(left + mid) / 2, dip], [mid, tip],
            [(mid + right) / 2, dip], [right, tip], [right, base]]);
        dc.fillRectangle(left, base + 2, right - left + 1, h / 10 + 1);
        if (rank > 10) {
            var jewel = w / 14 + 1;
            dc.setColor(0xFFFF55, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(left, tip, jewel);
            dc.fillCircle(mid, tip, jewel);
            dc.fillCircle(right, tip, jewel);
        }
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
