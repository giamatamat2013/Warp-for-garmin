import Toybox.Lang;
import Toybox.WatchUi;

(:extendedCode)
class PiMemoryDelegate extends WatchUi.BehaviorDelegate {

    private var _view as PiMemoryView;

    function initialize(view as PiMemoryView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        _view.handleTap(coords[0], coords[1]);
        return true;
    }

    // UP/LEFT and DOWN/RIGHT step through the keys, ENTER types the digit.
    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_UP || key == WatchUi.KEY_LEFT) {
            _view.stepCursor(-1);
        } else if (key == WatchUi.KEY_DOWN || key == WatchUi.KEY_RIGHT) {
            _view.stepCursor(1);
        } else if (key == WatchUi.KEY_ENTER) {
            _view.pressCursor();
        } else {
            return false;
        }
        return true;
    }

}
