import Toybox.Lang;
import Toybox.WatchUi;

(:bigGames :extendedCode)
class TennisDelegate extends GameInput {

    private var _view as TennisView;

    function initialize(view as TennisView) {
        GameInput.initialize(view);
        _swipes = true;
        _view = view;
        GameMenu.restore(view, "tennis", settings());
    }

    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_LEFT || key == WatchUi.KEY_UP) {
            _view.move(-0.35);
        } else if (key == WatchUi.KEY_RIGHT || key == WatchUi.KEY_DOWN) {
            _view.move(0.35);
        } else if (key == WatchUi.KEY_ENTER || key == WatchUi.KEY_START) {
            _view.action();
        } else {
            return GameInput.onKey(keyEvent);
        }
        return true;
    }

    // A tap moves there and swings.
    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        _view.moveTo(clickEvent.getCoordinates()[0]);
        _view.action();
        return true;
    }

    function onDrag(dragEvent as WatchUi.DragEvent) as Boolean {
        _view.moveTo(dragEvent.getCoordinates()[0]);
        return true;
    }

    function onMenu() as Boolean {
        GameMenu.open(_view, settings());
        return true;
    }

    private function settings() as Array<Array> {
        return [GameMenu.level(Rez.Strings.menu_label_difficulty, :setDifficulty, [[0.01, 40], [0.013, 35], [0.016, 32], [0.021, 28], [0.028, 25]]), GameMenu.speed(GameMenu.STANDARD_SPEEDS)];
    }

}
