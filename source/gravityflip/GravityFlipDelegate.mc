import Toybox.Lang;
import Toybox.WatchUi;

(:extraGames :extendedCode)
class GravityFlipDelegate extends GameInput {

    private var _view as GravityFlipView;

    function initialize(view as GravityFlipView) {
        GameInput.initialize(view);
        _view = view;
        GameMenu.restore(view, "gravityflip", settings());
    }

    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_ENTER || key == WatchUi.KEY_START || key == WatchUi.KEY_UP || key == WatchUi.KEY_DOWN) {
            _view.flipGravity();
            return true;
        }
        return false;
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        _view.flipGravity();
        return true;
    }

    function onMenu() as Boolean {
        GameMenu.open(_view, settings());
        return true;
    }

    private function settings() as Array<Array> {
        return [GameMenu.speed(GameMenu.STANDARD_SPEEDS)];
    }

}
