import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Base delegate of every game: Back pauses (the game stops in its onHide and
// resumes in onShow), and Back again on the pause card leaves the game.
// A game that is already over leaves at once.
// A game that swipes or drags sets _swipes: a right swipe (the system's back
// gesture) then belongs to the game, and only the Back button pauses. Its onKey
// must end in GameInput.onKey.
(:extendedCode)
class GameInput extends WatchUi.BehaviorDelegate {

    private var _game; // untyped: only some games have isGameOver()
    protected var _swipes as Boolean = false;

    // Watches where the swipe is the only Back (monkey.jungle): there a second
    // right swipe in a row pauses, so a swipe game can still be left.
    (:backKey) private const ONLY_SWIPE_BACK = false;
    (:noBackKey) private const ONLY_SWIPE_BACK = true;
    private var _lastSwipeBack as Number = -1000;

    function initialize(game as WatchUi.View) {
        BehaviorDelegate.initialize();
        _game = game;
    }

    // Returning false for a swipe hands it on to onSwipe, and for the button to onKey.
    function onBack() as Boolean {
        if (_game has :isGameOver && _game.isGameOver()) {
            if (!_swipes) {
                return false;
            }
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
            return true;
        }
        if (_swipes) {
            if (ONLY_SWIPE_BACK) {
                var now = System.getTimer();
                if (now - _lastSwipeBack < 600) {
                    return pause();
                }
                _lastSwipeBack = now;
            }
            return false;
        }
        return pause();
    }

    function onSwipe(swipeEvent as WatchUi.SwipeEvent) as Boolean {
        return _swipes && swipeEvent.getDirection() == WatchUi.SWIPE_RIGHT;
    }

    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        return _swipes && keyEvent.getKey() == WatchUi.KEY_ESC && pause();
    }

    private function pause() as Boolean {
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
