import Toybox.Lang;
import Toybox.WatchUi;

(:bigGames :extendedCode)
class PoolDelegate extends GameInput {

    private var _view as PoolView;

    function initialize(view as PoolView) {
        GameInput.initialize(view);
        _view = view;
        GameMenu.restore(view, "pool", settings());
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        _view.handleTap(coords[0], coords[1]);
        return true;
    }

    // Buttons: UP/DOWN turn the cue, ENTER starts the power bar and then shoots.
    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_UP || key == WatchUi.KEY_LEFT) {
            _view.turn(-1);
        } else if (key == WatchUi.KEY_DOWN || key == WatchUi.KEY_RIGHT) {
            _view.turn(1);
        } else if (key == WatchUi.KEY_ENTER) {
            _view.pressEnter();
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
        return [[Rez.Strings.menu_label_mode, :setPlayers, [Rez.Strings.mode_vs_watch, Rez.Strings.mode_two_players], [1, 2]]];
    }

}
