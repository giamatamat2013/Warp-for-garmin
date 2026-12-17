import Toybox.Lang;
import Toybox.WatchUi;

(:mediumGames :extendedCode)
class SimonDelegate extends GameInput {

    private var _view as SimonView;

    function initialize(view as SimonView) {
        GameInput.initialize(view);
        _view = view;
        GameMenu.restore(view, "simon", settings());
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        _view.handleTap(coords[0], coords[1]);
        return true;
    }

    // Buttons: UP/DOWN step through the pads, LEFT/RIGHT move a column, ENTER presses.
    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_UP) {
            _view.stepCursor(-1);
        } else if (key == WatchUi.KEY_DOWN) {
            _view.stepCursor(1);
        } else if (key == WatchUi.KEY_LEFT) {
            _view.moveColumn(-1);
        } else if (key == WatchUi.KEY_RIGHT) {
            _view.moveColumn(1);
        } else if (key == WatchUi.KEY_ENTER) {
            _view.pressCursor();
        } else {
            return false;
        }
        return true;
    }

    function onMenu() as Boolean {
        GameMenu.open(_view, settings());
        return true;
    }

    private function settings() as Array<Array> {
        return [GameMenu.level(Rez.Strings.menu_label_difficulty, :setDifficulty, [[1, 3], [1, 1], [1, 0], [2, 0], [3, 0]]), GameMenu.speed([0.6, 0.8, 1.0, 1.4, 1.9])];
    }

}
