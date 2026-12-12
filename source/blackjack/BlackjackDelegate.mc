import Toybox.Lang;
import Toybox.WatchUi;

(:bigGames :extendedCode)
class BlackjackDelegate extends WatchUi.BehaviorDelegate {

    private var _view as BlackjackView;

    function initialize(view as BlackjackView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        _view.handleTap(clickEvent.getCoordinates()[0]);
        return true;
    }

    // Buttons: ENTER deals / hits, UP raises the bet or hits, DOWN lowers it or stands.
    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_ENTER) {
            _view.press(0);
        } else if (key == WatchUi.KEY_UP) {
            _view.press(1);
        } else if (key == WatchUi.KEY_DOWN) {
            _view.press(-1);
        } else {
            return false;
        }
        return true;
    }

    // Reset: back to 100 chips.
    function onMenu() as Boolean {
        GameMenu.open(_view, []);
        return true;
    }

}
