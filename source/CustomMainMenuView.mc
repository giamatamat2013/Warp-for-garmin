import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

// Custom main menu: a row of category chips on top (Recent, Arcade, Puzzle,
// Board, Sport, All, Random) above a scrollable three-column grid of game tiles.
//
// Chips scroll left/right. "Random" is the last chip and starts a random
// available game instead of filtering the grid.
//
// Add a game in Games.mc (it's filtered out automatically for non-touch
// devices if listed in TOUCH_ONLY_GAMES here).
class CustomMainMenuView extends WatchUi.View {

    private const COLUMNS = 3;
    private const TILE_HEIGHT = 74;
    private const ICON_BOX = 32;
    private const GRID_MARGIN = 6;
    private const GRID_GAP = 4;
    private const CHIP_H = 26;
    private const CHIP_W = 58;
    private const CHIP_GAP = 4;
    private const CHIP_PAD = 6;
    private const CHIP_COUNT = 7;

    // Special filters, stored alongside the Games.CAT_* values in _chipFilters.
    private const FILTER_RECENT = -1;
    private const FILTER_ALL = -2;
    private const FILTER_RANDOM = -3;

    private const TOUCH_ONLY_GAMES = [:item_2048, :item_snake, :item_tictactoe, :item_simon, :item_tetris, :item_draw, :item_wordrush, :item_checkers,
        // No key handling at all (tap/drag only); on button-only watches such
        // as the Forerunner 55 they showed up but could not be played.
        :item_memorymatch, :item_whack, :item_connect4, :item_minesweeper, :item_slidepuzzle, :item_reversi, :item_bowling];
    // Kept in sync with the (:heavyGames) annotation - see Games.HAS_HEAVY_GAMES.
    private const HEAVY_GAMES = [:item_bowling, :item_invaders];
    // Kept in sync with the (:bigGames) annotation - see Games.HAS_BIG_GAMES.
    private const BIG_GAMES = [:item_chess, :item_checkers];
    // Kept in sync with the (:gyroGames) annotation - see Games.HAS_GYRO_GAMES.
    private const GYRO_GAMES = [:item_tiltmaze, :item_balanceball];

    private var _allItems as Array<Number> = [];  // every game available on this device, default order
    private var _items as Array<Number> = [];     // indices into Games for the current category, in display order
    private var _labels as Array<String> = [];    // parallel to Games.IDS
    private var _chipFilters as Array<Number> = [];
    private var _chipLabels as Array<String> = [];
    private var _chip as Number = 0;
    private var _focusChips as Boolean = false;
    private var _selected as Number = 0;
    private var _scrollY as Number = 0;
    private var _chipScroll as Number = 0;
    private var _width as Number = 0;
    private var _height as Number = 0;
    // Last-played order of each game (parallel to Games.KEYS). Read once per
    // refresh: sorting would otherwise hit storage on every comparison, which made
    // startup slow.
    private var _played as Array<Number> = [];

    function initialize() {
        View.initialize();
        refreshPlayed();
        var labelIds = Games.labels();
        var touch = System.getDeviceSettings().isTouchScreen;
        for (var i = 0; i < labelIds.size(); i++) {
            _labels.add(WatchUi.loadResource(labelIds[i]) as String);
            if ((touch || TOUCH_ONLY_GAMES.indexOf(Games.IDS[i]) < 0) &&
                (Games.HAS_HEAVY_GAMES || HEAVY_GAMES.indexOf(Games.IDS[i]) < 0) &&
                (Games.HAS_BIG_GAMES || BIG_GAMES.indexOf(Games.IDS[i]) < 0) &&
                (Games.HAS_GYRO_GAMES || GYRO_GAMES.indexOf(Games.IDS[i]) < 0)) {
                _allItems.add(i);
            }
        }
        sortItems(_allItems);

        _chipFilters = [FILTER_RECENT, Games.CAT_ARCADE, Games.CAT_PUZZLE, Games.CAT_BOARD,
            Games.CAT_SPORT, FILTER_ALL, FILTER_RANDOM];
        _chipLabels = [
            WatchUi.loadResource(Rez.Strings.cat_recent) as String,
            WatchUi.loadResource(Rez.Strings.cat_arcade) as String,
            WatchUi.loadResource(Rez.Strings.cat_puzzle) as String,
            WatchUi.loadResource(Rez.Strings.cat_board) as String,
            WatchUi.loadResource(Rez.Strings.cat_sport) as String,
            WatchUi.loadResource(Rez.Strings.cat_all) as String,
            WatchUi.loadResource(Rez.Strings.cat_random) as String];

        // Open on Recent when there is history, otherwise on All.
        _chip = hasRecent() ? 0 : 5;
        rebuildItems();
    }

    private function sortItems(items as Array<Number>) as Void {
        var i = 1;
        while (i < items.size()) {
            var current = items[i];
            var j = i - 1;
            while (j >= 0 && comesAfter(items[j], current)) {
                items[j + 1] = items[j];
                j--;
            }
            items[j + 1] = current;
            i++;
        }
    }

    // Game indices double as priorities: a lower index comes earlier.
    private function refreshPlayed() as Void {
        _played = [] as Array<Number>;
        for (var i = 0; i < Games.KEYS.size(); i++) {
            _played.add(HighScores.getPlayedOrder(Games.KEYS[i]));
        }
    }

    private function comesAfter(left as Number, right as Number) as Boolean {
        var leftRecent = _played[left];
        var rightRecent = _played[right];
        if (leftRecent != rightRecent) {
            return leftRecent < rightRecent;
        }
        return left > right;
    }

    private function hasRecent() as Boolean {
        for (var i = 0; i < _allItems.size(); i++) {
            if (_played[_allItems[i]] > 0) {
                return true;
            }
        }
        return false;
    }

    // Recent: most recently played first.
    private function sortRecent(list as Array<Number>) as Void {
        var i = 1;
        while (i < list.size()) {
            var current = list[i];
            var currentOrder = _played[current];
            var j = i - 1;
            while (j >= 0 && _played[list[j]] < currentOrder) {
                list[j + 1] = list[j];
                j--;
            }
            list[j + 1] = current;
            i++;
        }
    }

    // Rebuilds _items for the selected chip. Random is not a filter, so it keeps
    // the previous list.
    private function rebuildItems() as Void {
        var filter = _chipFilters[_chip];
        if (filter == FILTER_RANDOM) {
            return;
        }
        var list = [] as Array<Number>;
        for (var i = 0; i < _allItems.size(); i++) {
            var game = _allItems[i];
            if (filter == FILTER_ALL) {
                list.add(game);
            } else if (filter == FILTER_RECENT) {
                if (_played[game] > 0) {
                    list.add(game);
                }
            } else if (Games.CATEGORIES[game] == filter) {
                list.add(game);
            }
        }
        if (filter == FILTER_RECENT) {
            sortRecent(list);
        }
        _items = list;
        _selected = 0;
        _scrollY = 0;
    }

    private function setChip(chip as Number) as Void {
        if (chip < 0 || chip >= CHIP_COUNT) {
            return;
        }
        _chip = chip;
        refreshPlayed();
        rebuildItems();
        ensureChipVisible();
        WatchUi.requestUpdate();
    }

    private function randomId() as Symbol? {
        var n = _allItems.size();
        if (n == 0) {
            return null;
        }
        var r = Math.rand();
        if (r < 0) {
            r = -r;
        }
        return Games.IDS[_allItems[r % n]] as Symbol;
    }

    function markPlayed(id as Symbol) as Void {
        var i = Games.IDS.indexOf(id);
        if (i >= 0) {
            HighScores.markPlayed(Games.KEYS[i]);
        }
    }

    function onLayout(dc as Dc) as Void {
        _width = dc.getWidth();
        _height = dc.getHeight();
    }

    function itemCount() as Number {
        return _items.size();
    }

    function selectedIndex() as Number {
        return _selected;
    }

    function idAt(index as Number) as Symbol {
        return Games.IDS[_items[index]] as Symbol;
    }

    // Visible grid height, below the chip row.
    private function gridTop() as Number {
        return CHIP_H + 4;
    }

    private function gridHeight() as Number {
        return _height - gridTop();
    }

    function isChipArea(y as Number) as Boolean {
        return y >= 0 && y < CHIP_H;
    }

    // Index of the chip under screen x, or -1.
    function chipAt(x as Number) as Number {
        var c = (x + _chipScroll - CHIP_PAD) / (CHIP_W + CHIP_GAP);
        if (x + _chipScroll < CHIP_PAD || c < 0 || c >= CHIP_COUNT) {
            return -1;
        }
        return c;
    }

    // Tap on a chip: returns a game id to launch for Random, otherwise selects the chip.
    function tapChip(chip as Number) as Symbol? {
        _focusChips = false;
        if (_chipFilters[chip] == FILTER_RANDOM) {
            _chip = chip;
            WatchUi.requestUpdate();
            return randomId();
        }
        setChip(chip);
        return null;
    }

    // Moves the selection by tile index and keeps the selected tile visible.
    function moveSelection(delta as Number) as Void {
        var next = _selected + delta;
        if (next < 0) {
            next = 0;
        } else if (next > _items.size() - 1) {
            next = _items.size() - 1;
        }
        _selected = next;
        ensureVisible();
        WatchUi.requestUpdate();
    }

    // Button navigation. UP from the top grid row moves focus to the chip row.
    // In the chip row UP/LEFT and DOWN/RIGHT step between chips, so watches with
    // only UP and DOWN buttons can reach every chip. ENTER returns to the grid.
    function moveUp() as Void {
        if (_focusChips) {
            setChip(_chip - 1);
        } else if (_selected < COLUMNS) {
            _focusChips = true;
            ensureChipVisible();
            WatchUi.requestUpdate();
        } else {
            moveSelection(-COLUMNS);
        }
    }

    function moveDown() as Void {
        if (_focusChips) {
            setChip(_chip + 1);
        } else {
            moveSelection(COLUMNS);
        }
    }

    function moveLeft() as Void {
        if (_focusChips) {
            setChip(_chip - 1);
        } else {
            moveSelection(-1);
        }
    }

    function moveRight() as Void {
        if (_focusChips) {
            setChip(_chip + 1);
        } else {
            moveSelection(1);
        }
    }

    // ENTER: on the chip row, Random launches a game and other chips return to the
    // grid. In the grid it launches the selected tile.
    function activate() as Symbol? {
        if (_focusChips) {
            if (_chipFilters[_chip] == FILTER_RANDOM) {
                return randomId();
            }
            _focusChips = false;
            WatchUi.requestUpdate();
            return null;
        }
        if (_items.size() == 0) {
            return null;
        }
        return idAt(_selected);
    }

    // Returns the tile index at screen coordinates, or -1 outside the grid.
    function rowAt(x as Number, y as Number) as Number {
        var top = gridTop();
        if (y < top) {
            return -1;
        }
        var tileWidth = (_width - GRID_MARGIN * 2 - GRID_GAP * (COLUMNS - 1)) / COLUMNS;
        var column = ((x - GRID_MARGIN) / (tileWidth + GRID_GAP)).toNumber();
        var row = ((y - top + _scrollY) / TILE_HEIGHT).toNumber();
        if (x < GRID_MARGIN || x >= _width - GRID_MARGIN || y > _height || column < 0 || column >= COLUMNS || row < 0) {
            return -1;
        }
        var index = row * COLUMNS + column;
        if (index >= _items.size()) {
            return -1;
        }
        return index;
    }

    function setSelected(index as Number) as Void {
        if (index >= 0 && index < _items.size()) {
            _focusChips = false;
            _selected = index;
            ensureVisible();
            WatchUi.requestUpdate();
        }
    }

    function scroll(deltaPixels as Number) as Void {
        _scrollY += deltaPixels;
        clampScroll();
        WatchUi.requestUpdate();
    }

    private function ensureVisible() as Void {
        var top = (_selected / COLUMNS).toNumber() * TILE_HEIGHT;
        var bottom = top + TILE_HEIGHT;
        if (top < _scrollY) {
            _scrollY = top;
        } else if (bottom > _scrollY + gridHeight()) {
            _scrollY = bottom - gridHeight();
        }
        clampScroll();
    }

    private function clampScroll() as Void {
        var totalRows = ((_items.size() + COLUMNS - 1) / COLUMNS).toNumber();
        var maxScroll = totalRows * TILE_HEIGHT - gridHeight();
        if (maxScroll < 0) {
            maxScroll = 0;
        }
        if (_scrollY < 0) {
            _scrollY = 0;
        } else if (_scrollY > maxScroll) {
            _scrollY = maxScroll;
        }
    }

    // Keeps the selected chip inside the horizontal chip row.
    private function ensureChipVisible() as Void {
        var left = CHIP_PAD + _chip * (CHIP_W + CHIP_GAP);
        var right = left + CHIP_W;
        if (left < _chipScroll) {
            _chipScroll = left - CHIP_PAD;
        } else if (right - _chipScroll > _width - CHIP_PAD) {
            _chipScroll = right - (_width - CHIP_PAD);
        }
        var maxScroll = CHIP_PAD * 2 + CHIP_COUNT * (CHIP_W + CHIP_GAP) - _width;
        if (maxScroll < 0) {
            maxScroll = 0;
        }
        if (_chipScroll < 0) {
            _chipScroll = 0;
        } else if (_chipScroll > maxScroll) {
            _chipScroll = maxScroll;
        }
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        drawChips(dc);

        if (_items.size() == 0) {
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(_width / 2, _height / 2, Graphics.FONT_XTINY, WatchUi.loadResource(Rez.Strings.menu_empty_recent) as String, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        }

        var i = 0;
        while (i < _items.size()) {
            var rowTop = (i / COLUMNS).toNumber() * TILE_HEIGHT - _scrollY + gridTop();
            if (rowTop + TILE_HEIGHT >= gridTop() && rowTop <= _height) {
                drawTile(dc, i, rowTop);
            }
            i++;
        }

        drawScrollbar(dc);
    }

    private function drawChips(dc as Dc) as Void {
        for (var c = 0; c < CHIP_COUNT; c++) {
            var x = CHIP_PAD + c * (CHIP_W + CHIP_GAP) - _chipScroll;
            if (x + CHIP_W < 0 || x > _width) {
                continue;
            }
            var isCurrent = (c == _chip);
            var isRandom = (_chipFilters[c] == FILTER_RANDOM);
            var textColor = Graphics.COLOR_LT_GRAY;

            if (isCurrent && _focusChips) {
                dc.setColor(Graphics.COLOR_DK_BLUE, Graphics.COLOR_TRANSPARENT);
                dc.fillRoundedRectangle(x, 2, CHIP_W, CHIP_H - 4, 8);
                textColor = Graphics.COLOR_WHITE;
            } else if (isCurrent) {
                dc.setColor(Graphics.COLOR_BLUE, Graphics.COLOR_TRANSPARENT);
                dc.drawRoundedRectangle(x, 2, CHIP_W, CHIP_H - 4, 8);
                textColor = Graphics.COLOR_WHITE;
            } else {
                dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
                dc.drawRoundedRectangle(x, 2, CHIP_W, CHIP_H - 4, 8);
            }
            if (isRandom && !isCurrent) {
                textColor = Graphics.COLOR_ORANGE;
            }

            dc.setColor(textColor, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x + CHIP_W / 2, CHIP_H / 2, Graphics.FONT_XTINY, _chipLabels[c], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    private function drawTile(dc as Dc, index as Number, rowTop as Number) as Void {
        var item = _items[index];
        var isSelected = (!_focusChips && index == _selected);
        var tileWidth = (_width - GRID_MARGIN * 2 - GRID_GAP * (COLUMNS - 1)) / COLUMNS;
        var column = index % COLUMNS;
        var tileX = GRID_MARGIN + column * (tileWidth + GRID_GAP);

        if (isSelected) {
            dc.setColor(Graphics.COLOR_DK_BLUE, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(tileX, rowTop + 2, tileWidth, TILE_HEIGHT - 4, 8);
        } else {
            dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawRoundedRectangle(tileX, rowTop + 2, tileWidth, TILE_HEIGHT - 4, 8);
        }

        var iconColor = isSelected ? Graphics.COLOR_WHITE : Graphics.COLOR_LT_GRAY;
        var iconX = tileX + (tileWidth - ICON_BOX) / 2;
        var iconY = rowTop + 6;
        GameIcons.draw(dc, item, iconX, iconY, iconColor);

        if (Games.NEW_GAMES.indexOf(Games.IDS[item]) >= 0) {
            dc.setColor(Graphics.COLOR_ORANGE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(tileX + tileWidth - 3, rowTop + 4, Graphics.FONT_XTINY, WatchUi.loadResource(Rez.Strings.badge_new) as String, Graphics.TEXT_JUSTIFY_RIGHT);
        }

        var textColor = isSelected ? Graphics.COLOR_WHITE : Graphics.COLOR_LT_GRAY;
        dc.setColor(textColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(tileX + tileWidth / 2, rowTop + TILE_HEIGHT - 16, Graphics.FONT_XTINY, _labels[item], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function drawScrollbar(dc as Dc) as Void {
        var totalRows = ((_items.size() + COLUMNS - 1) / COLUMNS).toNumber();
        var totalHeight = totalRows * TILE_HEIGHT;
        var visible = gridHeight();
        if (totalHeight <= visible) {
            return;
        }
        var trackH = visible - 8;
        var barH = trackH * visible / totalHeight;
        if (barH < 16) {
            barH = 16;
        }
        var maxScroll = totalHeight - visible;
        var barY = gridTop() + 4 + (trackH - barH) * _scrollY / maxScroll;
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(_width - 6, barY, 3, barH, 2);
    }

}
