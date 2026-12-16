import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

(:bigGames :extendedCode)
class DrawDelegate extends GameInput {

    private const HOLD_MS = 500;

    private var _view as DrawView;
    private var _enterDownMs as Number = 0;

    function initialize(view as DrawView) {
        GameInput.initialize(view);
        _swipes = true;
        _view = view;
    }

    function onDrag(dragEvent as WatchUi.DragEvent) as Boolean {
        var coords = dragEvent.getCoordinates();
        var type = dragEvent.getType();
        if (type == WatchUi.DRAG_TYPE_START) {
            _view.startStroke(coords[0], coords[1]);
        } else if (type == WatchUi.DRAG_TYPE_CONTINUE) {
            _view.extendStroke(coords[0], coords[1]);
        } else if (type == WatchUi.DRAG_TYPE_STOP) {
            _view.endStroke(coords[0], coords[1]);
        }
        return true;
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        // No drag below API 3.3: one tap starts a shape, the next one ends it.
        if (!_view.handleTap(coords[0], coords[1]) && !(WatchUi has :DragEvent)) {
            _view.tapStroke(coords[0], coords[1]);
        }
        return true;
    }

    // Swipe left is a quick shortcut for undo, without opening the menu.
    // Other directions fall through so the default back-swipe still works.
    function onSwipe(swipeEvent as WatchUi.SwipeEvent) as Boolean {
        if (swipeEvent.getDirection() == WatchUi.SWIPE_LEFT) {
            _view.undoLast();
            return true;
        }
        return GameInput.onSwipe(swipeEvent);
    }

    // Buttons: UP/DOWN/LEFT/RIGHT move the crosshair. A short ENTER puts the pen
    // down or lifts it; holding ENTER opens the toolbar.
    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_UP) {
            _view.moveCursor(0, -1);
        } else if (key == WatchUi.KEY_DOWN) {
            _view.moveCursor(0, 1);
        } else if (key == WatchUi.KEY_LEFT) {
            _view.moveCursor(-1, 0);
        } else if (key == WatchUi.KEY_RIGHT) {
            _view.moveCursor(1, 0);
        } else if (key == WatchUi.KEY_ENTER) {
            _enterDownMs = System.getTimer();
        } else {
            return GameInput.onKey(keyEvent);
        }
        return true;
    }

    function onKeyReleased(keyEvent as WatchUi.KeyEvent) as Boolean {
        if (keyEvent.getKey() != WatchUi.KEY_ENTER) {
            return false;
        }
        if (System.getTimer() - _enterDownMs >= HOLD_MS) {
            _view.liftPen();
            openToolbar();
        } else {
            _view.togglePen();
        }
        return true;
    }

    function onMenu() as Boolean {
        _view.liftPen();
        openToolbar();
        return true;
    }

    private function openToolbar() as Void {
        var toolbar = new DrawToolbarView(_view);
        WatchUi.pushView(toolbar, new DrawToolbarDelegate(_view, toolbar), WatchUi.SLIDE_UP);
    }

}
