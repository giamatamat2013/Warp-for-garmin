import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

// Shared sizing helper for games that draw a square board. On round screens
// a square's corners reach farther from the center than its edges, so the
// board must shrink to the circle's inscribed square (side = radius*sqrt(2))
// to stay clear of the bezel; rectangular screens just get a flat margin.
module BoardMetrics {

    function isRoundScreen() as Boolean {
        return (System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_ROUND);
    }

    function squareBoardSize(width as Number, height as Number, marginPx as Number) as Number {
        var minDim = (width < height ? width : height);
        if (isRoundScreen()) {
            return (minDim / 2.0 * Math.sqrt(2.0) * 0.94).toNumber();
        }
        return minDim - marginPx;
    }

    // Allowed range [min, max] for the left edge of an object w wide whose bottom
    // sits at bottomY, keeping margin px from the edge. On a round display the
    // edges narrow toward the top and bottom, so the range follows the circle's
    // chord at bottomY (the narrowest part of the object); rectangular screens
    // keep the full width.
    function xRangeAt(width as Number, height as Number, bottomY as Float, w as Float, margin as Float) as Array<Float> {
        var minX = margin;
        var maxX = width - w - margin;
        if (isRoundScreen()) {
            var r = width / 2.0;
            var dy = bottomY - height / 2.0;
            var halfChord = (r * r - dy * dy > 0.0) ? Math.sqrt(r * r - dy * dy).toFloat() : 0.0;
            minX = r - halfChord + margin;
            maxX = r + halfChord - w - margin;
        }
        return [minX, maxX];
    }

}
