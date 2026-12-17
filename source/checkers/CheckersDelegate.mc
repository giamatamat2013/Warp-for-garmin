import Toybox.Lang;
import Toybox.WatchUi;

(:bigGames :extendedCode)
class CheckersDelegate extends GameInput {

    private var _view as CheckersView;

    function initialize(view as CheckersView) {
        GameInput.initialize(view);
        _view = view;
        GameMenu.restore(view, "checkers", settings());
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        _view.handleTap(coords[0], coords[1]);
        return true;
    }

    // Buttons: UP/DOWN step through the dark squares, LEFT/RIGHT move along a row,
    // ENTER selects a piece or moves the selected one.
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
        GameMenu.openOptions(_view, settings()[0], true);
        return true;
    }
    private function settings() as Array<Array> {
        return [[Rez.Strings.menu_label_difficulty, :setDifficulty, [Rez.Strings.menu_label_easy, Rez.Strings.menu_label_normal, Rez.Strings.menu_label_hard], [0, 1, 2]]];
    }

}
