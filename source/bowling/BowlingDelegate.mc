import Toybox.Lang;
import Toybox.WatchUi;

(:heavyGames :extendedCode)
class BowlingDelegate extends WatchUi.BehaviorDelegate {

    private var _view as BowlingView;

    function initialize(view as BowlingView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onDrag(dragEvent as WatchUi.DragEvent) as Boolean {
        if (_view.isGameOver()) {
            if (dragEvent.getType() == WatchUi.DRAG_TYPE_STOP) {
                _view.resetGame();
            }
            return true;
        }

        var coords = dragEvent.getCoordinates();
        var type = dragEvent.getType();
        if (type == WatchUi.DRAG_TYPE_START) {
            _view.startAim(coords[0], coords[1]);
        } else if (type == WatchUi.DRAG_TYPE_CONTINUE) {
            _view.updateAim(coords[0], coords[1]);
        } else if (type == WatchUi.DRAG_TYPE_STOP) {
            _view.releaseAim(coords[0], coords[1]);
        }
        return true;
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        if (_view.isGameOver()) {
            _view.resetGame();
        }
        return true;
    }

    // Buttons: LEFT/RIGHT turn the throw, UP/DOWN change its strength, ENTER throws
    // (or starts a new game after the last frame).
    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (_view.isGameOver()) {
            if (key == WatchUi.KEY_ENTER) {
                _view.resetGame();
                return true;
            }
            return false;
        }
        if (key == WatchUi.KEY_LEFT) {
            _view.turnAim(-0.1);
        } else if (key == WatchUi.KEY_RIGHT) {
            _view.turnAim(0.1);
        } else if (key == WatchUi.KEY_UP) {
            _view.changePull(6.0);
        } else if (key == WatchUi.KEY_DOWN) {
            _view.changePull(-6.0);
        } else if (key == WatchUi.KEY_ENTER) {
            _view.throwBall();
        } else {
            return false;
        }
        return true;
    }

}
