import Toybox.Lang;
import Toybox.WatchUi;

(:mediumGames :extendedCode)
class ConnectFourDelegate extends GameInput {

    private var _view as ConnectFourView;

    function initialize(view as ConnectFourView) {
        GameInput.initialize(view);
        _view = view;
        GameMenu.restore(view, "connect4", settings());
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        _view.handleTap(coords[0], coords[1]);
        return true;
    }

    // Buttons: LEFT/UP and RIGHT/DOWN move the cursor, ENTER drops a disc.
    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_LEFT || key == WatchUi.KEY_UP) {
            _view.moveCursor(-1);
        } else if (key == WatchUi.KEY_RIGHT || key == WatchUi.KEY_DOWN) {
            _view.moveCursor(1);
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
