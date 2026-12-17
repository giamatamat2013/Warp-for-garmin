import Toybox.Lang;
import Toybox.WatchUi;

(:mediumGames :extendedCode)
class Game2048Delegate extends GameInput {

    private var _view as Game2048View;

    function initialize(view as Game2048View) {
        GameInput.initialize(view);
        _swipes = true;
        _view = view;
        GameMenu.restore(view, "game2048", settings());
    }

    function onSwipe(swipeEvent as WatchUi.SwipeEvent) as Boolean {
        _view.handleSwipe(swipeEvent.getDirection());
        return true;
    }

    // Buttons: UP/DOWN/LEFT/RIGHT slide the board. ENTER switches UP/DOWN to
    // left/right for watches that have only those two keys.
    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        var sideways = _view.isSideways();
        if (key == WatchUi.KEY_UP) {
            _view.handleSwipe(sideways ? WatchUi.SWIPE_LEFT : WatchUi.SWIPE_UP);
        } else if (key == WatchUi.KEY_DOWN) {
            _view.handleSwipe(sideways ? WatchUi.SWIPE_RIGHT : WatchUi.SWIPE_DOWN);
        } else if (key == WatchUi.KEY_LEFT) {
            _view.handleSwipe(WatchUi.SWIPE_LEFT);
        } else if (key == WatchUi.KEY_RIGHT) {
            _view.handleSwipe(WatchUi.SWIPE_RIGHT);
        } else if (key == WatchUi.KEY_ENTER) {
            _view.toggleSideways();
        } else {
            return GameInput.onKey(keyEvent);
        }
        return true;
    }

    function onMenu() as Boolean {
        GameMenu.openOptions(_view, settings()[0], true);
        return true;
    }

    private function settings() as Array<Array> {
        return [[Rez.Strings.menu_label_board_size, :setBoardSize, [Rez.Strings.board_size_5x5, Rez.Strings.board_size_4x4, Rez.Strings.board_size_3x3], [5, 4, 3], [3, 8, 4]]];
    }

}
