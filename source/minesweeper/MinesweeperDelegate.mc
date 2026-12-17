import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

(:bigGames :extendedCode)
class MinesweeperDelegate extends GameInput {

    private const FLAG_HOLD_MS = 500;

    private var _view as MinesweeperView;
    private var _enterDownMs as Number = 0;

    function initialize(view as MinesweeperView) {
        GameInput.initialize(view);
        _view = view;
        GameMenu.restore(view, "minesweeper", settings());
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        _view.handleTap(coords[0], coords[1]);
        return true;
    }

    // Holding a cell places or removes a flag on it.
    function onHold(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        _view.toggleFlag(coords[0], coords[1]);
        return true;
    }

    // Buttons: UP/DOWN step through the cells, LEFT/RIGHT move a column. ENTER
    // opens the cell on release; holding ENTER for a moment flags it instead.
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
            _enterDownMs = System.getTimer();
        } else {
            return false;
        }
        return true;
    }

    function onKeyReleased(keyEvent as WatchUi.KeyEvent) as Boolean {
        if (keyEvent.getKey() != WatchUi.KEY_ENTER) {
            return false;
        }
        if (System.getTimer() - _enterDownMs >= FLAG_HOLD_MS) {
            _view.flagCursor();
        } else {
            _view.pressCursor();
        }
        return true;
    }

    function onMenu() as Boolean {
        GameMenu.open(_view, settings());
        return true;
    }

    private function settings() as Array<Array> {
        return [[Rez.Strings.menu_label_board_size, :setBoardSize, [Rez.Strings.board_size_8x8, Rez.Strings.board_size_10x10, Rez.Strings.board_size_12x12], [8, 10, 12]]];
    }

}
