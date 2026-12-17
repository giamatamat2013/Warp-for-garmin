import Toybox.Lang;
import Toybox.WatchUi;

(:extendedCode)
class RacingDelegate extends GameInput {

    private var _view as RacingView;

    function initialize(view as RacingView) {
        GameInput.initialize(view);
        _swipes = true;
        _view = view;
        GameMenu.restore(view, "racing", settings());
    }

    function onSwipe(swipeEvent as WatchUi.SwipeEvent) as Boolean {
        var direction = swipeEvent.getDirection();
        if (direction == WatchUi.SWIPE_LEFT) {
            _view.moveLane(-1);
        } else if (direction == WatchUi.SWIPE_RIGHT) {
            _view.moveLane(1);
        } else {
            return false;
        }
        return true;
    }

    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_LEFT || key == WatchUi.KEY_UP) {
            _view.moveLane(-1);
        } else if (key == WatchUi.KEY_RIGHT || key == WatchUi.KEY_DOWN) {
            _view.moveLane(1);
        } else {
            return GameInput.onKey(keyEvent);
        }
        return true;
    }

    function onMenu() as Boolean {
        GameMenu.open(_view, settings());
        return true;
    }

    (:richGfx)
    private function settings() as Array<Array> {
        var list = baseSettings();
        list.add([Rez.Strings.menu_label_style, :setPixel, [Rez.Strings.style_normal, Rez.Strings.style_pixel], [false, true]]);
        return list;
    }

    (:plainGfx)
    private function settings() as Array<Array> {
        return baseSettings();
    }

    private function baseSettings() as Array<Array> {
        return [GameMenu.level(Rez.Strings.menu_label_difficulty, :setDifficulty, [1.6, 1.3, 1.0, 0.75, 0.55]), [Rez.Strings.menu_label_lanes, :setLaneCount, [Rez.Strings.lanes_2, Rez.Strings.lanes_3, Rez.Strings.lanes_4, Rez.Strings.lanes_5], [2, 3, 4, 5]], GameMenu.speed(GameMenu.STANDARD_SPEEDS)];
    }

}
