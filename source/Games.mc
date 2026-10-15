import Toybox.Lang;

// The game list shared by the main menu and its icons, as parallel arrays
// (cheaper in app memory than one dictionary per game).
//
// Order is the default discovery order for a new user: a game's index is its
// priority, lower appears earlier. Previously played games are still promoted
// above unplayed ones by CustomMainMenuView's recent-play sorting.
//
// Add a game: insert it at a deliberate position in IDS, KEYS, labels() and
// GameIcons.ICONS (same index in each), then handle its id in
// CustomMainMenuDelegate.select().
module Games {

    // Whether this build includes the :heavyGames-annotated games (Bowling,
    // Invaders - the largest always-on games). False on the lowest-memory
    // devices, where monkey.jungle excludes that code entirely to fit the
    // 96KB/128KB limit; see CustomMainMenuView and MainMenuDelegate.
    (:heavyGames)
    const HAS_HEAVY_GAMES = true;
    (:noHeavyGames)
    const HAS_HEAVY_GAMES = false;

    // Whether this build includes the :bigGames-annotated touch games (Chess, Checkers).
    // False on 128KB devices, where they don't fit alongside everything else.
    (:bigGames)
    const HAS_BIG_GAMES = true;
    (:noBigGames)
    const HAS_BIG_GAMES = false;

    // Whether this build includes the :gyroGames-annotated games (Tilt Maze, Balance
    // Ball), which are steered by tilting the watch. False on devices without a
    // gyroscope; see monkey.jungle.
    (:gyroGames)
    const HAS_GYRO_GAMES = true;
    (:noGyroGames)
    const HAS_GYRO_GAMES = false;

    const IDS = [:item_draw, :item_breakout, :item_memorymatch, :item_invaders, :item_whack,
        :item_racing, :item_gravityflip, :item_asteroid, :item_bowling, :item_connect4,
        :item_dvd, :item_tetris, :item_2048, :item_minesweeper, :item_wordrush, :item_flappy, :item_dino, :item_catch,
        :item_tiltmaze, :item_slidepuzzle, :item_lightsout, :item_pong, :item_snake, :item_simon,
        :item_balanceball, :item_reversi, :item_checkers, :item_chess, :item_tictactoe];

    // Stable storage keys for recent-play tracking; never rename.
    const KEYS = ["draw", "breakout", "memorymatch", "invaders", "whack",
        "racing", "gravityflip", "asteroid", "bowling", "connect4",
        "dvd", "tetris", "2048", "minesweeper", "wordrush", "flappy", "dino", "catch",
        "tiltmaze", "slidepuzzle", "lightsout", "pong", "snake", "simon",
        "balanceball", "reversi", "checkers", "chess", "tictactoe"];

    // Main-menu categories, parallel to IDS (see CustomMainMenuView's chip row).
    // Draw is filed under Puzzle as the closest fit; move it if that's wrong.
    const CAT_ARCADE = 0;
    const CAT_PUZZLE = 1;
    const CAT_BOARD = 2;
    const CAT_SPORT = 3;
    const CATEGORIES = [CAT_PUZZLE, CAT_ARCADE, CAT_PUZZLE, CAT_ARCADE, CAT_ARCADE,
        CAT_SPORT, CAT_ARCADE, CAT_ARCADE, CAT_SPORT, CAT_BOARD,
        CAT_ARCADE, CAT_PUZZLE, CAT_PUZZLE, CAT_PUZZLE, CAT_PUZZLE, CAT_ARCADE, CAT_ARCADE, CAT_ARCADE,
        CAT_PUZZLE, CAT_PUZZLE, CAT_PUZZLE, CAT_SPORT, CAT_ARCADE, CAT_PUZZLE,
        CAT_SPORT, CAT_BOARD, CAT_BOARD, CAT_BOARD, CAT_BOARD];

    // Games added in the latest update; they get a "NEW" badge in the menu.
    // Add an id when a game ships and remove it in the next update.
    const NEW_GAMES = [:item_catch, :item_lightsout] as Array<Symbol>;

    function labels() as Array<ResourceId> {
        return [Rez.Strings.game_draw, Rez.Strings.game_breakout, Rez.Strings.game_memorymatch,
            Rez.Strings.game_invaders, Rez.Strings.game_whack, Rez.Strings.game_racing,
            Rez.Strings.game_gravityflip, Rez.Strings.game_asteroid, Rez.Strings.game_bowling,
            Rez.Strings.game_connect4, Rez.Strings.game_dvd, Rez.Strings.game_tetris, Rez.Strings.game_2048,
            Rez.Strings.game_minesweeper, Rez.Strings.game_wordrush, Rez.Strings.game_flappy,
            Rez.Strings.game_dino, Rez.Strings.game_catch, Rez.Strings.game_tiltmaze, Rez.Strings.game_slidepuzzle,
            Rez.Strings.game_lightsout, Rez.Strings.game_pong, Rez.Strings.game_snake, Rez.Strings.game_simon,
            Rez.Strings.game_balanceball, Rez.Strings.game_reversi, Rez.Strings.game_checkers,
            Rez.Strings.game_chess, Rez.Strings.game_tictactoe];
    }
}
