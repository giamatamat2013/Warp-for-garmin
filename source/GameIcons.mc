import Toybox.Graphics;
import Toybox.Lang;

// Small vector-style icons for the main menu, one per game. Connect IQ has
// no SVG renderer, so each icon is a list of basic Graphics primitives
// inside an x,y,size bounding box.
//
// Icons are stored as compact drawing-command strings instead of code: on
// 96KB devices the old per-icon drawer functions cost ~9KB of app memory.
// Coordinates are absolute pixels for the menu's 38px icon box.
//
// Format: a command letter followed by its arguments, each argument one
// character whose value is (char code - 48), so '0' = 0, '9' = 9, ':' = 10,
// 'A' = 17, 'V' = 38. x/y arguments are offsets from the icon's top-left.
//   R x y w h    fillRectangle          r x y w h   drawRectangle
//   Q x y w h rad fillRoundedRectangle
//   C x y rad    fillCircle             c x y rad   drawCircle
//   L x1 y1 x2 y2 drawLine
//   P n x1 y1 .. fillPolygon with n points
//   K black      G dark gray            W back to the icon color
//
// Add a game here: insert its string in ICONS at the same index as in Games.IDS.
module GameIcons {

    // One string per game, in the same order as Games.IDS.
    const ICONS = [
        "P56Q;FJ7O<?KP36Q;F<M",  // draw
        "R1294R;294RE294R1794R;794RE794CCG2R;P?3",  // breakout
        "C::7CL:7CCH7",  // bubblepop
        "CCC@KCCC9WcC@3cCF3",  // pool
        "P3C5QG5GC<G7CJG7P3CFIR=R",  // solitaire
        "Q22??3QC2??3Q2C??3QCC??3",  // memorymatch
        "R48N4R;<4DRG<4@RGL84",  // pimemory
        "Q86D=3L=6;3LG6I3R8C43RHC43KC>;2CF;2WQ;L?42RAI33",  // invaders
        "r48@JQA4BJ3KP4J;OAJGEA",  // blackjack
        "c8L6cCL6cNL6CCD7",  // whack
        "LC2CBP4:HCBLHCNP3LHSCSMKC?G1W",  // fishing
        "r2:>FrG:>FQ;4@N3KCCC5",  // colorclash
        "Q;3?N4GC:93CK93C:L3CKL3",  // racing
        "c??:LFFPPCN94",  // tennis
        "R35N4R3KN4R>>88L8<8ILM<MI",  // gravityflip
        "C:84CL<6P4CC;PCMJP",  // asteroid
        "CCL5R28<6RF8<6R4B>6RHB<6",  // hoproad
        "CC62C><2CH<2CCL5",  // bowling
        "r22RRC:L4CCL4CLL4",  // connect4
        "r22RRL66@FQAIB:3",  // dvd
        "R=;99RF;99R4D99R=D99",  // tetris
        "r22@@rF4<<r6H88rDD@@",  // 2048
        "L>2>TLH2HTL2>T>L2HTHCCC5",  // minesweeper
        "R308<R3I8<CIA6P3O?UAOD",  // flappy
        "R7;?<RC399R9G49RBG49P37=1;7B",  // dino
        "R4N<3RFF<3R8><3C>74",  // skyjump
        "C885CJ>4R4LN6",  // catch
        "r33NNL3=F=L?=?HL?HRHC983",  // tiltmaze
        "Q22@@2QD2@@2Q2D@@2",  // slidepuzzle
        "R22::r>2::RJ2::r2>::R>>::rJ>::R2J::r>J::RJJ::",  // lightsout
        "R2;5?RN;5?CCC3",  // pong
        "Q0G662Q9G662Q9;662QB;662QBG662QMG662CR:3",  // snake
        "C<<5CJ<5C<J5CJJ5",  // simon
        "L4JQEP3?GFFCPCC=5",  // balanceball
        "r22RRKC<<5WCJ<5C<J5KCJJ5W",  // reversi
        "r22RRGR:288RJ288R2:88RB:88R:B88RJB88R2J88RBJ88W",  // checkers
        "r22RRR=F<:CC?6LC6C=L@9F9",  // chess
        "L<2<SLI2ISL2<S<L2ISIL33;;L;33;cNN4"  // tictactoe
    ];

    // Draws game index's icon with its top-left at x,y.
    function draw(dc as Graphics.Dc, game as Number, x as Number, y as Number, color as Number) as Void {
        var d = (ICONS[game] as String).toUtf8Array();
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);

        var p = 0;
        var n = d.size();
        while (p < n) {
            var op = d[p];
            if (op == 75) { // 'K'
                dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
                p += 1;
            } else if (op == 71) { // 'G'
                dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
                p += 1;
            } else if (op == 87) { // 'W'
                dc.setColor(color, Graphics.COLOR_TRANSPARENT);
                p += 1;
            } else if (op == 80) { // 'P'
                var count = d[p + 1] - 48;
                var pts = [];
                for (var k = 0; k < count; k++) {
                    pts.add([x + d[p + 2 + k * 2] - 48, y + d[p + 3 + k * 2] - 48]);
                }
                dc.fillPolygon(pts);
                p += 2 + count * 2;
            } else {
                var a = x + d[p + 1] - 48;
                var b = y + d[p + 2] - 48;
                var c = d[p + 3] - 48;
                if (op == 67) { // 'C'
                    dc.fillCircle(a, b, c);
                    p += 4;
                } else if (op == 99) { // 'c'
                    dc.drawCircle(a, b, c);
                    p += 4;
                } else {
                    var e = d[p + 4] - 48;
                    if (op == 82) { // 'R'
                        dc.fillRectangle(a, b, c, e);
                    } else if (op == 114) { // 'r'
                        dc.drawRectangle(a, b, c, e);
                    } else if (op == 76) { // 'L'
                        dc.drawLine(a, b, x + c, y + e);
                    } else if (op == 81) { // 'Q'
                        dc.fillRoundedRectangle(a, b, c, e, d[p + 5] - 48);
                        p += 1;
                    }
                    p += 5;
                }
            }
        }
    }

}
