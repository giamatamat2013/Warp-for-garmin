import Toybox.Lang;
import Toybox.WatchUi;

(:bigGames :extendedCode)
class BubblePopDelegate extends WatchUi.BehaviorDelegate {

    private var _view as BubblePopView;

    function initialize(view as BubblePopView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    // Touch: turn toward the tap and fire (or start a new game after the end).
    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        _view.aimAt(coords[0], coords[1]);
        _view.fire();
        return true;
    }

    // Buttons: LEFT/UP and RIGHT/DOWN turn the shooter, ENTER fires.
    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_LEFT || key == WatchUi.KEY_UP) {
            _view.aimBy(-1);
        } else if (key == WatchUi.KEY_RIGHT || key == WatchUi.KEY_DOWN) {
            _view.aimBy(1);
        } else if (key == WatchUi.KEY_ENTER) {
            _view.fire();
        } else {
            return false;
        }
        return true;
    }

}
