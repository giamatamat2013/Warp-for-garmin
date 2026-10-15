import Toybox.Lang;
import Toybox.WatchUi;

(:bigGames :extendedCode)
class RoadHopDelegate extends WatchUi.BehaviorDelegate {

    private var _view as RoadHopView;

    function initialize(view as RoadHopView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        _view.tapAt(coords[0], coords[1]);
        return true;
    }

    // Buttons: UP/DOWN hop, LEFT/RIGHT sidestep, ENTER swaps UP/DOWN to sidesteps.
    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_UP) {
            _view.hopUp();
        } else if (key == WatchUi.KEY_DOWN) {
            _view.hopDown();
        } else if (key == WatchUi.KEY_LEFT) {
            _view.sidestep(-1);
        } else if (key == WatchUi.KEY_RIGHT) {
            _view.sidestep(1);
        } else if (key == WatchUi.KEY_ENTER) {
            _view.pressEnter();
        } else {
            return false;
        }
        return true;
    }

}
