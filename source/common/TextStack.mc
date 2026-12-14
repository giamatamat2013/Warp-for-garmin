import Toybox.Graphics;
import Toybox.Lang;

// Draws a vertical stack of centered text lines around cy. Each line takes its
// height from its own font, so lines in different sizes never overlap on any
// screen (fixed y offsets did, on larger watches).
(:bigGames :extendedCode)
module TextStack {

    function draw(dc as Graphics.Dc, cx as Number, cy as Number, texts as Array<String>, fonts as Array, gap as Number) as Void {
        var heights = [] as Array<Number>;
        var total = (texts.size() - 1) * gap;
        for (var i = 0; i < texts.size(); i++) {
            var h = dc.getFontHeight(fonts[i] as Graphics.FontDefinition);
            heights.add(h);
            total += h;
        }
        var y = cy - total / 2;
        for (var i = 0; i < texts.size(); i++) {
            dc.drawText(cx, y, fonts[i] as Graphics.FontDefinition, texts[i], Graphics.TEXT_JUSTIFY_CENTER);
            y += heights[i] + gap;
        }
    }
}
