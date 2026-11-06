import Toybox.Lang;
import Toybox.WatchUi;

(:extraGames :extendedCode)
class SkyJumpDelegate extends WatchUi.BehaviorDelegate {

    private var _view as SkyJumpView;

    function initialize(view as SkyJumpView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        if (_view.isGameOver()) {
            _view.resetGame();
        } else {
            _view.steer(clickEvent.getCoordinates()[0] < _view.width() / 2 ? -1 : 1);
        }
        return true;
    }

    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_LEFT || key == WatchUi.KEY_UP) {
            _view.steer(-1);
        } else if (key == WatchUi.KEY_RIGHT || key == WatchUi.KEY_DOWN) {
            _view.steer(1);
        } else if (key == WatchUi.KEY_ENTER || key == WatchUi.KEY_START) {
            if (_view.isGameOver()) {
                _view.resetGame();
            }
        } else {
            return false;
        }
        return true;
    }

    function onMenu() as Boolean {
        GameMenu.open(_view, [GameMenu.level(Rez.Strings.menu_label_difficulty, :setDifficulty, [0.7, 0.85, 1.0, 1.2, 1.4])]);
        return true;
    }

}
