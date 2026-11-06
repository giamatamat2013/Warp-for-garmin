import Toybox.Lang;
import Toybox.WatchUi;

(:extraGames :extendedCode)
class LightsOutDelegate extends WatchUi.BehaviorDelegate {

    private var _view as LightsOutView;

    function initialize(view as LightsOutView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    // Touch: press the light under the finger.
    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        _view.tapAt(coords[0], coords[1]);
        return true;
    }

    // Buttons: LEFT/UP step back through the lights, RIGHT/DOWN step forward, ENTER presses.
    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_LEFT || key == WatchUi.KEY_UP) {
            _view.stepCursor(-1);
            return true;
        }
        if (key == WatchUi.KEY_RIGHT || key == WatchUi.KEY_DOWN) {
            _view.stepCursor(1);
            return true;
        }
        if (key == WatchUi.KEY_ENTER) {
            _view.pressCursor();
            return true;
        }
        return false;
    }

}
