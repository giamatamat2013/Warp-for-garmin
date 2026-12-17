import Toybox.Lang;
import Toybox.WatchUi;

(:extendedCode)
class BreakoutDelegate extends GameInput {

    private var _view as BreakoutView;

    function initialize(view as BreakoutView) {
        GameInput.initialize(view);
        _swipes = true;
        _view = view;
        GameMenu.restore(view, "breakout", settings());
    }

    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_LEFT || key == WatchUi.KEY_UP) {
            _view.movePaddle(-14.0);
            return true;
        } else if (key == WatchUi.KEY_RIGHT || key == WatchUi.KEY_DOWN) {
            _view.movePaddle(14.0);
            return true;
        } else if (key == WatchUi.KEY_ENTER || key == WatchUi.KEY_START) {
            _view.setBoostActive(true);
            return true;
        }
        return GameInput.onKey(keyEvent);
    }

    function onKeyReleased(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_ENTER || key == WatchUi.KEY_START) {
            _view.setBoostActive(false);
            return true;
        }
        return false;
    }

    function onDrag(dragEvent as WatchUi.DragEvent) as Boolean {
        var x = dragEvent.getCoordinates()[0];
        _view.setPaddleCenterX(x);
        return true;
    }

    function onSwipe(swipeEvent as WatchUi.SwipeEvent) as Boolean {
        var direction = swipeEvent.getDirection();
        if (direction == WatchUi.SWIPE_LEFT) {
            _view.movePaddle(-24.0);
            return true;
        } else if (direction == WatchUi.SWIPE_RIGHT) {
            _view.movePaddle(24.0);
            return true;
        }
        return false;
    }

    function onMenu() as Boolean {
        GameMenu.open(_view, settings());
        return true;
    }

    private function settings() as Array<Array> {
        var settings = [GameMenu.level(Rez.Strings.menu_label_difficulty, :setDifficulty, [1.6, 1.3, 1.0, 0.75, 0.55]), GameMenu.speed(GameMenu.STANDARD_SPEEDS)];
        // setDepth exists only in the 3D (richGfx) build.
        if (_view has :setDepth) {
            settings.add(GameMenu.depth());
        }
        return settings;
    }

}
