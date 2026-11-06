import Toybox.Lang;
import Toybox.WatchUi;

// One shared settings menu for every game. It replaces a menu resource plus a
// delegate class per game and submenu, which cost ~25KB of app memory and kept
// the app from fitting on 128KB devices.
//
// A setting is [title, setter, labels, values] with an optional 5th element
// [min, max, default] that adds a "Custom..." number keypad option.
//   title  - Rez.Strings id shown in the main menu (and on the keypad)
//   setter - symbol of a one-argument method on the game view, called with values[i]
//   labels - Rez.Strings ids, one per value
module GameMenu {

    typedef Resettable as interface {
        function resetGame() as Void;
    };

    const IDS = [:i0, :i1, :i2, :i3, :i4, :i5, :i6, :i7];

    // Main menu: one entry per setting (each opens its options), then Reset.
    function open(view as Object, settings as Array<Array>) as Void {
        var menu = newMenu(Rez.Strings.menu_label_settings);
        var n = settings.size();
        for (var i = 0; i < n; i++) {
            addItem(menu, settings[i][0] as ResourceId, IDS[i]);
        }
        addItem(menu, Rez.Strings.menu_label_reset, IDS[n]);
        show(menu, view, settings, null);
    }

    // A single setting's options, followed by Reset when shown as the main menu.
    function openOptions(view as Object, setting as Array, withReset as Boolean) as Void {
        var menu = newMenu(setting[0] as ResourceId);
        var labels = setting[2] as Array;
        var n = labels.size();
        for (var i = 0; i < n; i++) {
            addItem(menu, labels[i] as ResourceId, IDS[i]);
        }
        if (setting.size() > 4) {
            addItem(menu, Rez.Strings.board_size_custom, IDS[n]);
            n++;
        }
        if (withReset) {
            addItem(menu, Rez.Strings.menu_label_reset, IDS[n]);
        }
        show(menu, view, null, setting);
    }

    // Menu2 (not the old Menu): it scrolls with UP/DOWN and selects with START on
    // button-only watches such as the Forerunner 55, where picking anything but
    // the first difficulty was reported to be impossible.
    (:modernApi)
    function newMenu(title as ResourceId) as Object {
        return new WatchUi.Menu2({:title => title});
    }
    (:modernApi)
    function addItem(menu as Object, label as ResourceId, id as Symbol) as Void {
        (menu as WatchUi.Menu2).addItem(new WatchUi.MenuItem(label, null, id, {}));
    }
    (:modernApi)
    function show(menu as Object, view as Object, settings as Array<Array>?, setting as Array?) as Void {
        WatchUi.pushView(menu as WatchUi.Menu2, new GameMenuDelegate(view, settings, setting), WatchUi.SLIDE_UP);
    }

    // Menu2 only exists from API 3.0. Watches whose firmware can be older
    // (:legacyApi builds, see monkey.jungle) get the classic Menu instead.
    (:legacyApi)
    function newMenu(title as ResourceId) as Object {
        var menu = new WatchUi.Menu();
        menu.setTitle(WatchUi.loadResource(title) as String);
        return menu;
    }
    (:legacyApi)
    function addItem(menu as Object, label as ResourceId, id as Symbol) as Void {
        (menu as WatchUi.Menu).addItem(WatchUi.loadResource(label) as String, id);
    }
    (:legacyApi)
    function show(menu as Object, view as Object, settings as Array<Array>?, setting as Array?) as Void {
        WatchUi.pushView(menu as WatchUi.Menu, new GameMenuLegacyDelegate(view, settings, setting), WatchUi.SLIDE_UP);
    }

    // Runs the chosen entry; the menu itself is already closed.
    function choose(view as Object, settings as Array<Array>?, setting as Array?, id as Symbol) as Void {
        var i = IDS.indexOf(id);
        if (settings != null) {
            if (i >= 0 && i < settings.size()) {
                openOptions(view, settings[i], false);
            } else {
                (view as Resettable).resetGame();
            }
            return;
        }

        var s = setting as Array;
        var values = s[3] as Array;
        var setter = view.method(s[1] as Symbol);
        if (i >= 0 && i < values.size()) {
            setter.invoke(values[i]);
        } else if (s.size() > 4 && i == values.size()) {
            var k = s[4] as Array<Number>;
            var keypad = new NumberKeypadView(WatchUi.loadResource(s[0] as ResourceId) as String, k[0], k[1], k[2]);
            WatchUi.pushView(keypad, new NumberKeypadDelegate(keypad, setter as Method(value as Number) as Void), WatchUi.SLIDE_UP);
        } else {
            (view as Resettable).resetGame();
        }
    }

    function speed(values as Array) as Array {
        return [Rez.Strings.menu_label_speed, :setSpeedMultiplier, [
            Rez.Strings.menu_label_speed_very_slow, Rez.Strings.menu_label_speed_slow,
            Rez.Strings.menu_label_speed_normal, Rez.Strings.menu_label_speed_fast,
            Rez.Strings.menu_label_speed_very_fast], values];
    }

    const STANDARD_SPEEDS = [0.6, 0.8, 1.0, 1.3, 1.6];

    // Five options labelled Very Easy .. Very Hard.
    function level(title as ResourceId, setter as Symbol, values as Array) as Array {
        return [title, setter, [
            Rez.Strings.menu_label_very_easy, Rez.Strings.menu_label_easy,
            Rez.Strings.menu_label_normal, Rez.Strings.menu_label_hard,
            Rez.Strings.menu_label_very_hard], values];
    }
}

(:modernApi)
class GameMenuDelegate extends WatchUi.Menu2InputDelegate {

    private var _view as Object;
    private var _settings as Array<Array>?;
    private var _setting as Array?;

    function initialize(view as Object, settings as Array<Array>?, setting as Array?) {
        Menu2InputDelegate.initialize();
        _view = view;
        _settings = settings;
        _setting = setting;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        // Menu2 never closes itself.
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        GameMenu.choose(_view, _settings, _setting, item.getId() as Symbol);
    }

}

(:legacyApi)
class GameMenuLegacyDelegate extends WatchUi.MenuInputDelegate {

    private var _view as Object;
    private var _settings as Array<Array>?;
    private var _setting as Array?;

    function initialize(view as Object, settings as Array<Array>?, setting as Array?) {
        MenuInputDelegate.initialize();
        _view = view;
        _settings = settings;
        _setting = setting;
    }

    // The classic Menu closes itself before this runs.
    function onMenuItem(item as Symbol) as Void {
        GameMenu.choose(_view, _settings, _setting, item);
    }

}
