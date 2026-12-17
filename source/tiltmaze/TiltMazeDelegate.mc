import Toybox.Lang;
import Toybox.WatchUi;

(:gyroGames :extendedCode)
class TiltMazeDelegate extends GameInput {

    private var _view as TiltMazeView;
    // Button-only watches (no LEFT/RIGHT keys): START switches UP/DOWN
    // between vertical and horizontal nudges.
    private var _horizontal as Boolean = false;

    function initialize(view as TiltMazeView) {
        GameInput.initialize(view);
        _view = view;
        GameMenu.restore(view, "tiltmaze", settings());
    }

    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_UP) {
            if (_horizontal) { _view.nudge(-18.0, 0.0); } else { _view.nudge(0.0, -18.0); }
            return true;
        } else if (key == WatchUi.KEY_DOWN) {
            if (_horizontal) { _view.nudge(18.0, 0.0); } else { _view.nudge(0.0, 18.0); }
            return true;
        } else if (key == WatchUi.KEY_LEFT) {
            _view.nudge(-18.0, 0.0);
            return true;
        } else if (key == WatchUi.KEY_RIGHT) {
            _view.nudge(18.0, 0.0);
            return true;
        } else if (key == WatchUi.KEY_ENTER || key == WatchUi.KEY_START) {
            _horizontal = !_horizontal;
            return true;
        }
        return false;
    }

    function onMenu() as Boolean {
        GameMenu.open(_view, settings());
        return true;
    }

    private function settings() as Array<Array> {
        return [[Rez.Strings.menu_label_board_size, :setGridSize, [Rez.Strings.board_size_7x7, Rez.Strings.board_size_9x9, Rez.Strings.board_size_11x11, Rez.Strings.board_size_13x13], [7, 9, 11, 13]]];
    }

}

