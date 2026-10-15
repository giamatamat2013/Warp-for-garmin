import Toybox.Lang;
import Toybox.WatchUi;

(:mediumGames :extendedCode)
class WordRushDelegate extends WatchUi.BehaviorDelegate {

    private var _view as WordRushView;

    function initialize(view as WordRushView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        _view.handleTap(coords[0], coords[1]);
        return true;
    }

    // Buttons: UP/LEFT and DOWN/RIGHT move through the letters and controls, ENTER picks.
    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_UP || key == WatchUi.KEY_LEFT) {
            _view.moveCursor(-1);
        } else if (key == WatchUi.KEY_DOWN || key == WatchUi.KEY_RIGHT) {
            _view.moveCursor(1);
        } else if (key == WatchUi.KEY_ENTER) {
            _view.pressCursor();
        } else {
            return false;
        }
        return true;
    }

    function onMenu() as Boolean {
        GameMenu.open(_view, []);
        return true;
    }

}

