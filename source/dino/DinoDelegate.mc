import Toybox.Lang;
import Toybox.WatchUi;

(:extendedCode)
class DinoDelegate extends GameInput {

    private var _view as DinoView;

    function initialize(view as DinoView) {
        GameInput.initialize(view);
        _view = view;
        GameMenu.restore(view, "dino", settings());
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        _view.jump();
        return true;
    }

    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_UP || key == WatchUi.KEY_ENTER) {
            _view.jump();
            return true;
        }
        return false;
    }

    function onMenu() as Boolean {
        GameMenu.open(_view, settings());
        return true;
    }

    private function settings() as Array<Array> {
        return [GameMenu.level(Rez.Strings.menu_label_cactus_height, :setCactusHeight, [0.6, 0.8, 1.0, 1.25, 1.5]), GameMenu.level(Rez.Strings.menu_label_cactus_frequency, :setSpawnFrequency, [1.6, 1.3, 1.0, 0.75, 0.55]), GameMenu.speed(GameMenu.STANDARD_SPEEDS)];
    }

}
