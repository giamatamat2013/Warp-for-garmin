import Toybox.Lang;
import Toybox.WatchUi;

(:extraGames :extendedCode)
class DvdDelegate extends GameInput {

    private var _view as DvdView;

    function initialize(view as DvdView) {
        GameInput.initialize(view);
        _view = view;
        GameMenu.restore(view, "dvd", settings());
    }

    // ENTER or a tap opens the shared pause card, like Back.
    function onSelect() as Boolean {
        return GameInput.onBack();
    }

    function onMenu() as Boolean {
        GameMenu.open(_view, settings());
        return true;
    }

    private function settings() as Array<Array> {
        return [GameMenu.speed([0.5, 0.75, 1.0, 1.5, 2.0])];
    }

}
