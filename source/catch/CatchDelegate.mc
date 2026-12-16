import Toybox.Lang;
import Toybox.WatchUi;

(:extraGames :extendedCode)
class CatchDelegate extends GameInput {

    private var _view as CatchView;

    function initialize(view as CatchView) {
        GameInput.initialize(view);
        _swipes = true;
        _view = view;
    }

    // Touch: the basket slides under the finger.
    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        _view.moveBasketTo(coords[0].toFloat());
        return true;
    }

    function onDrag(dragEvent as WatchUi.DragEvent) as Boolean {
        var coords = dragEvent.getCoordinates();
        _view.moveBasketTo(coords[0].toFloat());
        return true;
    }

    // Buttons: LEFT/UP and RIGHT/DOWN slide the basket; ENTER restarts after a game over.
    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_LEFT || key == WatchUi.KEY_UP) {
            _view.nudge(-1);
            return true;
        }
        if (key == WatchUi.KEY_RIGHT || key == WatchUi.KEY_DOWN) {
            _view.nudge(1);
            return true;
        }
        if (key == WatchUi.KEY_ENTER) {
            _view.restartIfOver();
            return true;
        }
        return GameInput.onKey(keyEvent);
    }

}
