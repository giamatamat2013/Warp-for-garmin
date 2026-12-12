# Project Instructions

## Adding Games

When adding a new game to the main menu:

- Add it to `source/Games.mc` (`IDS`, `KEYS`, `labels()`) and its icon string to `GameIcons.ICONS`, all at the same index, with a stable `key`. The index is the priority.
- Handle its id in `CustomMainMenuDelegate.select()`, or in `selectMediumGame()` / `selectBigGame()` if the game must be left out of the smallest builds (see the memory tiers below). Its classes then need the matching `(:mediumGames)` or `(:bigGames)` annotation.
- Annotate every class of the game with `:extendedCode` (merged into any existing annotation, e.g. `(:bigGames :extendedCode)`) so its code is paged in on demand instead of sitting in the heap on API 5.1+ devices.
- Every game must work with buttons (`onKey`), not only touch. Add the games' ids to the grid/list in `CustomMainMenuView` only through the tier lists (`MEDIUM_GAMES`, `BIG_GAMES`, `HEAVY_GAMES`, `GYRO_GAMES`), which must match the annotations.
- Memory tiers (`monkey.jungle`): `(:bigGames)` is left out of every 128KB-or-smaller build, `(:mediumGames)` of the 128KB and 96KB watches below API 5.1, `(:heavyGames)` and `(:extraGames)` of the 64KB API 1.4 watches (heavy also of the 96KB ones). A device that is over its limit fails the export with "exceeds the memory limit", so check a 128KB and a 96KB device after adding code.
- Fitting the build is not enough: below API 5.1 all game code sits in the heap, and the menu needs about 15KB more at runtime. Keep the `--build-stats 0` total at or below about 70% of the limit on those watches, or the first game crashes with Out Of Memory.
- Old watches (API below 3.0) have no `Application.Storage` or `Menu2`: use `HighScores.load()/save()` for storage and `GameMenu.open()` for menus, which switch on the `(:modernApi)` / `(:legacyApi)` annotations.
- Use `GameMenu.open()` for its settings menu instead of adding menu resources or menu delegate classes.
- Keep the default order based first on immediate fun and replay value for a new user. Lower indices appear earlier.
- Pi Memory (`resources-pi/pi.json`, 2000 digits, cut at runtime to freeMemory/8 in `PiMemoryView`): if RAM gets very tight, shorten the digits in that file (trim it last, after other savings).
- The app must fit 96KB/128KB devices: avoid large inline data (dictionaries, word lists, per-item dictionaries); put data in `resources/jsondata` and load it on demand. Run a full export to check.
- Put polished, visually engaging games that are fun and easy to understand first. Prefer games that visibly demonstrate effort and replay value over bare-minimum arcade mechanics.
- Place the new game deliberately in the order. Do not append it automatically to the end.
- Previously played games are still promoted above unplayed games by the recent-play sorting logic.

Current default discovery order:

1. Draw
2. Breakout
3. Bubble Pop
4. Memory Match
5. Space Invaders
6. Whack-a-Mole
7. Racing
8. Gravity Flip
9. Asteroid Dodge
10. Road Hop
11. Bowling
12. Connect Four
13. DVD Bounce
14. Tetris
15. 2048
16. Minesweeper
17. Flappy Bird
18. Dino Runner
19. Sky Jump
20. Catch
21. Tilt Maze
22. 15 Puzzle
23. Lights Out
24. Pong
25. Snake
26. Simon
27. Balance Ball
28. Reversi
29. Checkers
30. Chess
31. Tic-Tac-Toe

If the new game is more appealing to a new user than an existing entry, adjust the priorities of the affected games so the order remains intentional.


## Public text (store description, review replies, release notes)

- Never write things like "tested only in the simulator".

## GitHub releases

- Every version published on the Connect IQ store (https://apps.garmin.com/apps/94f228ea-ffbc-4b1c-8e92-7d6d8568280b) gets a matching GitHub release with the same version tag, starting from v12.2.
- Every release says what's new since the previous version.
- Attach only the per-device `.prg` files (sideload), zipped. Never attach the `.iq` package, the developer key or `debug.xml`, so nobody can upload the app to the store as their own.
