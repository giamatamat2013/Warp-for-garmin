import Toybox.Lang;
import Toybox.WatchUi;

(:mediumGames :extendedCode)
class FishingDelegate extends GameInput {

    private var _view as FishingView;

    function initialize(view as FishingView) {
        GameInput.initialize(view);
        _swipes = true;
        _view = view;
    }

    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_LEFT || key == WatchUi.KEY_UP) {
            _view.move(-0.1);
        } else if (key == WatchUi.KEY_RIGHT || key == WatchUi.KEY_DOWN) {
            _view.move(0.1);
        } else if (key == WatchUi.KEY_ENTER || key == WatchUi.KEY_START) {
            _view.reel();
        } else {
            return GameInput.onKey(keyEvent);
        }
        return true;
    }

    // A tap aims the boat there and reels in.
    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        _view.moveTo(clickEvent.getCoordinates()[0]);
        _view.reel();
        return true;
    }

    function onDrag(dragEvent as WatchUi.DragEvent) as Boolean {
        _view.moveTo(dragEvent.getCoordinates()[0]);
        return true;
    }
}
