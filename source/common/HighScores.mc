import Toybox.Lang;
import Toybox.Application;

// Persistent (survives app restarts and device reboots) high-score storage
// shared by every game. Each game uses its own storage key so scores don't
// collide.
module HighScores {

    const RECENT_COUNTER_KEY = "menu_recent_counter";

    // Application.Storage only exists from API 2.4. Watches whose firmware can be
    // older (:legacyApi builds, see monkey.jungle) use the app object store instead.
    (:modernApi)
    function load(key as String) as Application.PropertyValueType {
        return Application.Storage.getValue(key);
    }
    (:modernApi)
    function save(key as String, value as Application.PropertyValueType) as Void {
        Application.Storage.setValue(key, value);
    }
    (:legacyApi)
    function load(key as String) {
        return Application.getApp().getProperty(key);
    }
    (:legacyApi)
    function save(key as String, value) as Void {
        Application.getApp().setProperty(key, value);
    }

    function get(key as String) as Number {
        var v = load(key);
        if (v == null) {
            return 0;
        }
        return v as Number;
    }

    // Null when nothing has been recorded yet, distinct from a real 0 -
    // needed by games (like a timed maze) where 0 isn't a meaningful default.
    function getRaw(key as String) as Number? {
        return load(key) as Number?;
    }

    // Saves score as the new best under key if it beats the stored one.
    // Returns true if this was a new high score.
    function submit(key as String, score as Number) as Boolean {
        var best = get(key);
        if (score > best) {
            save(key, score);
            return true;
        }
        return false;
    }

    // Same as submit, but for timed challenges where finishing fast is the
    // goal, so a lower value is the better one.
    function submitFastest(key as String, timeMs as Number) as Boolean {
        var stored = getRaw(key);
        if (stored == null || timeMs < (stored as Number)) {
            save(key, timeMs);
            return true;
        }
        return false;
    }

    function markPlayed(key as String) as Void {
        var counter = get(RECENT_COUNTER_KEY) + 1;
        save(RECENT_COUNTER_KEY, counter);
        save("menu_recent_" + key, counter);
    }

    function getPlayedOrder(key as String) as Number {
        return get("menu_recent_" + key);
    }

}
