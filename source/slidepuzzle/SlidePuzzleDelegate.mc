import Toybox.Lang;
import Toybox.WatchUi;

(:mediumGames :extendedCode)
class SlidePuzzleDelegate extends GameInput {

    private var _view as SlidePuzzleView;

    function initialize(view as SlidePuzzleView) {
        GameInput.initialize(view);
        _view = view;
        GameMenu.restore(view, "slidepuzzle", settings());
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        _view.handleTap(coords[0], coords[1]);
        return true;
    }

    // Buttons: UP/DOWN step through the tiles, LEFT/RIGHT move a column, ENTER slides.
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
        return [[Rez.Strings.menu_label_board_size, :setBoardSize, [Rez.Strings.board_size_3x3, Rez.Strings.board_size_4x4, Rez.Strings.board_size_5x5], [3, 4, 5]]];
    }

}
