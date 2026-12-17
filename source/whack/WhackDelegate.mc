import Toybox.Lang;
import Toybox.WatchUi;

(:mediumGames :extendedCode)
class WhackDelegate extends GameInput {

    private var _view as WhackView;

    function initialize(view as WhackView) {
        GameInput.initialize(view);
        _view = view;
        GameMenu.restore(view, "whack", settings());
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        _view.handleTap(coords[0], coords[1]);
        return true;
    }

    // Buttons: UP/DOWN step through the holes, LEFT/RIGHT move a column, ENTER whacks.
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
        return [GameMenu.speed([0.7, 0.85, 1.0, 1.25, 1.6]), [Rez.Strings.menu_label_mode, :setSurvival, [Rez.Strings.mode_timed, Rez.Strings.mode_survival], [false, true]]];
    }

}
