import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.Lang;
import Toybox.System;

// Custom main menu: a scrollable two-column grid of game tiles.
//
// Add a game in Games.mc.
class CustomMainMenuView extends WatchUi.View {

    private const COLUMNS = 2;
    private const TILE_HEIGHT = 78;
    private const ICON_BOX = 38;
    private const GRID_MARGIN = 4;
    private const GRID_GAP = 4;
    // Kept in sync with the (:heavyGames) annotation - see Games.HAS_HEAVY_GAMES.
    private const HEAVY_GAMES = [:item_bowling, :item_invaders];
    // Kept in sync with the (:bigGames) annotation - see Games.HAS_BIG_GAMES.
    private const BIG_GAMES = [:item_chess, :item_checkers, :item_draw, :item_minesweeper, :item_bubblepop, :item_hoproad, :item_reversi,
        :item_pool, :item_solitaire, :item_blackjack, :item_colorclash, :item_tennis];
    // Kept in sync with the (:mediumGames) annotation - see Games.HAS_MEDIUM_GAMES.
    private const MEDIUM_GAMES = [:item_2048, :item_snake, :item_tictactoe, :item_simon, :item_tetris,
        :item_memorymatch, :item_whack, :item_connect4, :item_slidepuzzle, :item_fishing];
    // Kept in sync with the (:gyroGames) annotation - see Games.HAS_GYRO_GAMES.
    private const GYRO_GAMES = [:item_tiltmaze, :item_balanceball];
    // Kept in sync with the (:extraGames) annotation - see Games.HAS_EXTRA_GAMES.
    private const EXTRA_GAMES = [:item_dvd, :item_gravityflip, :item_catch, :item_lightsout, :item_skyjump];

    private var _items as Array<Number> = [];   // indices into Games, in display order
    private var _labels as Array<String> = [];  // parallel to Games.IDS
    private var _selected as Number = 0;
    private var _scrollY as Number = 0;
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
        for (var i = 0; i < labelIds.size(); i++) {
            _labels.add(WatchUi.loadResource(labelIds[i]) as String);
            if ((Games.HAS_MEDIUM_GAMES || MEDIUM_GAMES.indexOf(Games.IDS[i]) < 0) &&
                (Games.HAS_HEAVY_GAMES || HEAVY_GAMES.indexOf(Games.IDS[i]) < 0) &&
                (Games.HAS_BIG_GAMES || BIG_GAMES.indexOf(Games.IDS[i]) < 0) &&
                (Games.HAS_GYRO_GAMES || GYRO_GAMES.indexOf(Games.IDS[i]) < 0) &&
                (Games.HAS_EXTRA_GAMES || EXTRA_GAMES.indexOf(Games.IDS[i]) < 0)) {
                _items.add(i);
            }
        }
        sortItems(_items);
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

    // Returns the tile index at screen coordinates, or -1 outside the grid.
    function rowAt(x as Number, y as Number) as Number {
        var tileWidth = (_width - GRID_MARGIN * 2 - GRID_GAP) / COLUMNS;
        var column = ((x - GRID_MARGIN) / (tileWidth + GRID_GAP)).toNumber();
        var row = ((y + _scrollY) / TILE_HEIGHT).toNumber();
        if (x < GRID_MARGIN || x >= _width - GRID_MARGIN || y < 0 || y > _height || column < 0 || column >= COLUMNS || row < 0) {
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

    function isAtTop() as Boolean {
        return _scrollY == 0;
    }

    // Scrolls by the whole rows that fit on screen.
    function scrollPage(direction as Number) as Void {
        var rows = _height / TILE_HEIGHT;
        scroll(direction * TILE_HEIGHT * (rows > 1 ? rows : 1));
    }

    private function ensureVisible() as Void {
        var top = (_selected / COLUMNS).toNumber() * TILE_HEIGHT;
        var bottom = top + TILE_HEIGHT;
        if (top < _scrollY) {
            _scrollY = top;
        } else if (bottom > _scrollY + _height) {
            _scrollY = bottom - _height;
        }
        clampScroll();
    }

    private function clampScroll() as Void {
        var totalRows = ((_items.size() + COLUMNS - 1) / COLUMNS).toNumber();
        var maxScroll = totalRows * TILE_HEIGHT - _height;
        if (maxScroll < 0) {
            maxScroll = 0;
        }
        if (_scrollY < 0) {
            _scrollY = 0;
        } else if (_scrollY > maxScroll) {
            _scrollY = maxScroll;
        }
    }

    function onUpdate(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        Xmas.scene(dc);

        var i = 0;
        while (i < _items.size()) {
            var rowTop = (i / COLUMNS).toNumber() * TILE_HEIGHT - _scrollY;
            if (rowTop + TILE_HEIGHT >= 0 && rowTop <= _height) {
                drawTile(dc, i, rowTop);
            }
            i++;
        }

        // The garland goes over the tiles.
        Xmas.draw(dc, :lights, 0, 0, _width, _height);
        drawScrollbar(dc);
    }

    private function drawTile(dc as Dc, index as Number, rowTop as Number) as Void {
        var item = _items[index];
        var isSelected = (index == _selected);
        var tileWidth = (_width - GRID_MARGIN * 2 - GRID_GAP) / COLUMNS;
        var column = index % COLUMNS;
        var tileX = GRID_MARGIN + column * (tileWidth + GRID_GAP);

        if (Xmas.on()) {
            dc.setColor(isSelected ? 0xAA0000 : 0x005500, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(tileX, rowTop + 2, tileWidth, TILE_HEIGHT - 4, 8);
            dc.setColor(isSelected ? 0xFFAA00 : 0x00AA00, Graphics.COLOR_TRANSPARENT);
            dc.drawRoundedRectangle(tileX, rowTop + 2, tileWidth, TILE_HEIGHT - 4, 8);
            // Snow piled on top of the tile.
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(tileX + 2, rowTop + 2, tileWidth - 4, 5, 2);
            dc.fillCircle(tileX + tileWidth / 5, rowTop + 7, 3);
            dc.fillCircle(tileX + tileWidth * 2 / 3, rowTop + 6, 4);
        } else if (isSelected) {
            dc.setColor(Graphics.COLOR_DK_BLUE, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(tileX, rowTop + 2, tileWidth, TILE_HEIGHT - 4, 8);
            // Dark blue is black on two-colour screens (Instinct): the white frame marks the tile.
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawRoundedRectangle(tileX, rowTop + 2, tileWidth, TILE_HEIGHT - 4, 8);
        } else {
            dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawRoundedRectangle(tileX, rowTop + 2, tileWidth, TILE_HEIGHT - 4, 8);
        }

        var iconColor = isSelected ? Graphics.COLOR_WHITE : Graphics.COLOR_LT_GRAY;
        var iconX = tileX + (tileWidth - ICON_BOX) / 2;
        var iconY = rowTop + 8;
        GameIcons.draw(dc, item, iconX, iconY, iconColor);
        if (isSelected) {
            Xmas.draw(dc, :hat, iconX - 12, iconY - 4, 24, 20);
            Xmas.draw(dc, :tree, tileX + tileWidth - 22, rowTop + 14, 18, 26);
        }

        var textColor = isSelected ? Graphics.COLOR_WHITE : Graphics.COLOR_LT_GRAY;
        dc.setColor(textColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(tileX + tileWidth / 2, rowTop + TILE_HEIGHT - 18, Graphics.FONT_XTINY, _labels[item], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function drawScrollbar(dc as Dc) as Void {
        var totalRows = ((_items.size() + COLUMNS - 1) / COLUMNS).toNumber();
        var totalHeight = totalRows * TILE_HEIGHT;
        if (totalHeight <= _height) {
            return;
        }
        var trackH = _height - 8;
        var barH = trackH * _height / totalHeight;
        if (barH < 16) {
            barH = 16;
        }
        var maxScroll = totalHeight - _height;
        var barY = 4 + (trackH - barH) * _scrollY / maxScroll;
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(_width - 6, barY, 3, barH, 2);
    }

}
