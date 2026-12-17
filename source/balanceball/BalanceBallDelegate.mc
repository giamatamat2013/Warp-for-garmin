import Toybox.Lang;
import Toybox.WatchUi;

(:gyroGames :extendedCode)
class BalanceBallDelegate extends GameInput {

    private const NUDGE = 60.0;
    private var _view as BalanceBallView;
    // START switches UP/DOWN between vertical and horizontal nudges on
    // button-only watches without LEFT/RIGHT keys.
    private var _horizontal as Boolean = false;

    function initialize(view as BalanceBallView) {
        GameInput.initialize(view);
        _view = view;
        GameMenu.restore(view, "balanceball", settings());
    }

    // Tilt drives normal play; these keys are a fallback for devices or
    // simulators without live accelerometer input.
    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_UP) {
            if (_horizontal) { _view.nudge(-NUDGE, 0.0); } else { _view.nudge(0.0, -NUDGE); }
        } else if (key == WatchUi.KEY_DOWN) {
            if (_horizontal) { _view.nudge(NUDGE, 0.0); } else { _view.nudge(0.0, NUDGE); }
        } else if (key == WatchUi.KEY_LEFT) {
            _view.nudge(-NUDGE, 0.0);
        } else if (key == WatchUi.KEY_RIGHT) {
            _view.nudge(NUDGE, 0.0);
        } else if (key == WatchUi.KEY_ENTER || key == WatchUi.KEY_START) {
            _horizontal = !_horizontal;
        } else {
            return false;
        }
        return true;
    }

    function onMenu() as Boolean {
        GameMenu.open(_view, settings());
        return true;
    }

    private function settings() as Array<Array> {
        return [GameMenu.level(Rez.Strings.menu_label_difficulty, :setLevel, [[0.95, 0.35], [0.90, 0.45], [0.85, 0.55], [0.75, 0.7], [0.65, 0.85]])];
    }

}
