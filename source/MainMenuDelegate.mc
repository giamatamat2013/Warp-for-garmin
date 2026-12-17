import Toybox.Lang;
import Toybox.WatchUi;

class CustomMainMenuDelegate extends WatchUi.BehaviorDelegate {

    private var _view as CustomMainMenuView;
    private var _lastDragY as Number = 0;
    private var _dragged as Boolean = false;

    function initialize(view as CustomMainMenuView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    // Add a game here: give it a menu-item in resources/menus/menu.xml, then a
    // case below pushing its View+Delegate. If a game needs a feature not every
    // device has (a higher API level, a touchscreen, ...), hide its menu-item
    // for unsupported devices in Warp_for_garminApp.getInitialView() instead of
    // raising the requirement for everyone.
    function select(id as Symbol) as Void {
        _view.markPlayed(id);
        if (selectMediumGame(id)) {
            return;
        }
        if (selectHeavyGame(id)) {
            return;
        }
        if (selectBigGame(id)) {
            return;
        }
        if (selectGyroGame(id)) {
            return;
        }
        if (selectExtraGame(id)) {
            return;
        }
        if (id == :item_pimemory) {
            var view = new PiMemoryView();
            WatchUi.pushView(view, new PiMemoryDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_pong) {
            var view = new PongView();
            WatchUi.pushView(view, new PongDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_flappy) {
            var view = new FlappyView();
            WatchUi.pushView(view, new FlappyDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_breakout) {
            var view = new BreakoutView();
            WatchUi.pushView(view, new BreakoutDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_dino) {
            var view = new DinoView();
            WatchUi.pushView(view, new DinoDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_racing) {
            var view = new RacingView();
            WatchUi.pushView(view, new RacingDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_asteroid) {
            var view = new AsteroidView();
            WatchUi.pushView(view, new AsteroidDelegate(view), WatchUi.SLIDE_LEFT);
        }
    }

    // Games in Games.HAS_EXTRA_GAMES (see CustomMainMenuView.EXTRA_GAMES): always-on
    // games left out only on the 64KB API 1.4 watches, where the menu would
    // otherwise leave no memory to start a game (see monkey.jungle).
    (:extraGames)
    private function selectExtraGame(id as Symbol) as Boolean {
        if (id == :item_dvd) {
            var view = new DvdView();
            WatchUi.pushView(view, new DvdDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_gravityflip) {
            var view = new GravityFlipView();
            WatchUi.pushView(view, new GravityFlipDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_catch) {
            var view = new CatchView();
            WatchUi.pushView(view, new CatchDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_lightsout) {
            var view = new LightsOutView();
            WatchUi.pushView(view, new LightsOutDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_skyjump) {
            var view = new SkyJumpView();
            WatchUi.pushView(view, new SkyJumpDelegate(view), WatchUi.SLIDE_LEFT);
        } else {
            return false;
        }
        return true;
    }

    (:noExtraGames)
    private function selectExtraGame(id as Symbol) as Boolean {
        return false;
    }

    // Games in Games.HAS_HEAVY_GAMES (currently Bowling, Invaders - the
    // largest always-on games). Their code is left out on the lowest-memory
    // devices (see monkey.jungle) to keep the app fitting in 96KB/128KB.
    (:heavyGames)
    private function selectHeavyGame(id as Symbol) as Boolean {
        if (id == :item_bowling) {
            var view = new BowlingView();
            WatchUi.pushView(view, new BowlingDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_invaders) {
            var view = new InvadersView();
            WatchUi.pushView(view, new InvadersDelegate(view), WatchUi.SLIDE_LEFT);
        } else {
            return false;
        }
        return true;
    }

    (:noHeavyGames)
    private function selectHeavyGame(id as Symbol) as Boolean {
        return false;
    }

    // Games in Games.HAS_BIG_GAMES (see CustomMainMenuView.BIG_GAMES): too big for
    // 128KB devices, so their code is left out there (see monkey.jungle).
    (:bigGames)
    private function selectBigGame(id as Symbol) as Boolean {
        if (id == :item_chess) {
            var view = new ChessView();
            WatchUi.pushView(view, new ChessDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_checkers) {
            var view = new CheckersView();
            WatchUi.pushView(view, new CheckersDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_draw) {
            var view = new DrawView();
            WatchUi.pushView(view, new DrawDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_minesweeper) {
            var view = new MinesweeperView();
            WatchUi.pushView(view, new MinesweeperDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_bubblepop) {
            var view = new BubblePopView();
            WatchUi.pushView(view, new BubblePopDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_hoproad) {
            var view = new RoadHopView();
            WatchUi.pushView(view, new RoadHopDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_pool) {
            var view = new PoolView();
            WatchUi.pushView(view, new PoolDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_solitaire) {
            var view = new SolitaireView();
            WatchUi.pushView(view, new SolitaireDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_blackjack) {
            var view = new BlackjackView();
            WatchUi.pushView(view, new BlackjackDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_colorclash) {
            var view = new ColorClashView();
            WatchUi.pushView(view, new ColorClashDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_tennis) {
            var view = new TennisView();
            WatchUi.pushView(view, new TennisDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_reversi) {
            var view = new ReversiView();
            WatchUi.pushView(view, new ReversiDelegate(view), WatchUi.SLIDE_LEFT);
        } else {
            return false;
        }
        return true;
    }

    (:noBigGames)
    private function selectBigGame(id as Symbol) as Boolean {
        return false;
    }

    // Games in Games.HAS_GYRO_GAMES (Tilt Maze, Balance Ball): their code is left
    // out on devices without a gyroscope (see monkey.jungle).
    (:gyroGames)
    private function selectGyroGame(id as Symbol) as Boolean {
        if (id == :item_balanceball) {
            var view = new BalanceBallView();
            WatchUi.pushView(view, new BalanceBallDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_tiltmaze) {
            var view = new TiltMazeView();
            WatchUi.pushView(view, new TiltMazeDelegate(view), WatchUi.SLIDE_LEFT);
        } else {
            return false;
        }
        return true;
    }

    (:noGyroGames)
    private function selectGyroGame(id as Symbol) as Boolean {
        return false;
    }

    // Games in Games.HAS_MEDIUM_GAMES: button-playable touch games. Their code is
    // left out on the 96KB watches (see monkey.jungle), where the menu hides them.
    (:mediumGames)
    private function selectMediumGame(id as Symbol) as Boolean {
        if (id == :item_2048) {
            var view = new Game2048View();
            WatchUi.pushView(view, new Game2048Delegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_snake) {
            var view = new SnakeView();
            WatchUi.pushView(view, new SnakeDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_tictactoe) {
            var view = new TicTacToeView();
            WatchUi.pushView(view, new TicTacToeDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_simon) {
            var view = new SimonView();
            WatchUi.pushView(view, new SimonDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_tetris) {
            var view = new TetrisView();
            WatchUi.pushView(view, new TetrisDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_memorymatch) {
            var view = new MemoryMatchView();
            WatchUi.pushView(view, new MemoryMatchDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_whack) {
            var view = new WhackView();
            WatchUi.pushView(view, new WhackDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_connect4) {
            var view = new ConnectFourView();
            WatchUi.pushView(view, new ConnectFourDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_slidepuzzle) {
            var view = new SlidePuzzleView();
            WatchUi.pushView(view, new SlidePuzzleDelegate(view), WatchUi.SLIDE_LEFT);
        } else if (id == :item_fishing) {
            var view = new FishingView();
            WatchUi.pushView(view, new FishingDelegate(view), WatchUi.SLIDE_LEFT);
        } else {
            return false;
        }
        return true;
    }

    (:noMediumGames)
    private function selectMediumGame(id as Symbol) as Boolean {
        return false;
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var coords = clickEvent.getCoordinates();
        var row = _view.rowAt(coords[0], coords[1]);
        if (row >= 0) {
            _view.setSelected(row);
            select(_view.idAt(row));
            return true;
        }
        return false;
    }

    function onDrag(dragEvent as WatchUi.DragEvent) as Boolean {
        var y = dragEvent.getCoordinates()[1];
        var type = dragEvent.getType();
        _dragged = true;
        if (type == WatchUi.DRAG_TYPE_START) {
            _lastDragY = y;
        } else {
            _view.scroll(_lastDragY - y);
            _lastDragY = y;
        }
        return true;
    }

    // Drag events need API 3.3. Older touch watches (Vivoactive 3) only send swipes.
    function onSwipe(swipeEvent as WatchUi.SwipeEvent) as Boolean {
        var direction = swipeEvent.getDirection();
        // The first Vivoactive pages with left/right swipes; a right swipe at the top still exits.
        var forward = direction == WatchUi.SWIPE_UP || direction == WatchUi.SWIPE_LEFT;
        // Where drags arrive too, the grid has already followed the finger.
        if (_dragged) {
            return direction == WatchUi.SWIPE_UP || direction == WatchUi.SWIPE_DOWN;
        }
        if (direction == WatchUi.SWIPE_RIGHT && _view.isAtTop()) {
            return false;
        }
        _view.scrollPage(forward ? 1 : -1);
        return true;
    }

    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_UP) {
            // Steps one tile at a time (not a row of 2) so devices with only
            // UP/DOWN buttons - no LEFT/RIGHT - can still reach the right
            // column instead of being stuck in the left one forever.
            _view.moveSelection(-1);
        } else if (key == WatchUi.KEY_DOWN) {
            _view.moveSelection(1);
        } else if (key == WatchUi.KEY_LEFT) {
            _view.moveSelection(-1);
        } else if (key == WatchUi.KEY_RIGHT) {
            _view.moveSelection(1);
        } else if (key == WatchUi.KEY_ENTER) {
            select(_view.idAt(_view.selectedIndex()));
        } else {
            return false;
        }
        return true;
    }

}
