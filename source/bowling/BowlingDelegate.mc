import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

(:heavyGames :extendedCode)
class BowlingDelegate extends GameInput {

    private var _view as BowlingView;

    function initialize(view as BowlingView) {
        GameInput.initialize(view);
        _swipes = true;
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
        } else if (!(WatchUi has :DragEvent)) {
            // No drag below API 3.3: tap the sides to aim, top/bottom for strength, middle to throw.
            var coords = clickEvent.getCoordinates();
            var screen = System.getDeviceSettings();
            var x = coords[0] * 3 / screen.screenWidth;
            var y = coords[1] * 3 / screen.screenHeight;
            if (x == 0) {
                _view.turnAim(-0.1);
            } else if (x == 2) {
                _view.turnAim(0.1);
            } else if (y == 0) {
                _view.changePull(6.0);
            } else if (y == 2) {
                _view.changePull(-6.0);
            } else {
                _view.throwBall();
            }
        }
        return true;
    }

    // Buttons: UP/DOWN aim, ENTER, UP/DOWN set the strength, ENTER throws. LEFT/RIGHT also aim
    // (ENTER also starts a new game after the last frame).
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
            _view.buttonStep(-1);
        } else if (key == WatchUi.KEY_DOWN) {
            _view.buttonStep(1);
        } else if (key == WatchUi.KEY_ENTER) {
            _view.buttonEnter();
        } else {
            return GameInput.onKey(keyEvent);
        }
        return true;
    }

}
