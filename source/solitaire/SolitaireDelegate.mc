import Toybox.Lang;
import Toybox.WatchUi;

(:bigGames :extendedCode)
class SolitaireDelegate extends GameInput {

    private var _view as SolitaireView;

    function initialize(view as SolitaireView) {
        GameInput.initialize(view);
        _view = view;
        GameMenu.restore(view, "solitaire", settings());
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        _view.handleTap(coords[0], coords[1]);
        return true;
    }

    // Buttons: UP/DOWN move between piles, ENTER picks up / drops / draws.
    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_UP || key == WatchUi.KEY_LEFT) {
            _view.stepCursor(-1);
        } else if (key == WatchUi.KEY_DOWN || key == WatchUi.KEY_RIGHT) {
            _view.stepCursor(1);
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
        return [[Rez.Strings.menu_label_mode, :setDrawCount, [Rez.Strings.mode_draw1, Rez.Strings.mode_draw3], [1, 3]]];
    }

}
