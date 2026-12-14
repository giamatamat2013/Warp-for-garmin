import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Base delegate of every game: Back pauses (the game stops in its onHide and
// resumes in onShow), and Back again on the pause card leaves the game.
// A game that is already over leaves at once.
(:extendedCode)
class GameInput extends WatchUi.BehaviorDelegate {

    private var _game; // untyped: only some games have isGameOver()

    function initialize(game as WatchUi.View) {
        BehaviorDelegate.initialize();
        _game = game;
    }

    function onBack() as Boolean {
        if (_game has :isGameOver && _game.isGameOver()) {
            return false;
        }
        WatchUi.pushView(new PauseView(), new PauseDelegate(), WatchUi.SLIDE_IMMEDIATE);
        return true;
    }
}

// The shared pause screen (the game's onHide has stopped it).
(:extendedCode)
class PauseView extends WatchUi.View {

    function initialize() {
        View.initialize();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        Card.pause(dc);
    }
}

(:extendedCode)
class PauseDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    // Enter or a tap resumes.
    function onSelect() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        return true;
    }

    // Some watches send START/ENTER only as a key: any key but Back resumes.
    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        return keyEvent.getKey() != WatchUi.KEY_ESC && onSelect();
    }

    // Back leaves the game: pop the card, then the game.
    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}
