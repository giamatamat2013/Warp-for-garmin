# Project Instructions

## Adding Games

When adding a new game to the main menu:

- Add it to `source/Games.mc` (`IDS`, `KEYS`, `labels()`) and its icon string to `GameIcons.ICONS`, all at the same index, with a stable `key`. The index is the priority.
- Handle its id in `CustomMainMenuDelegate.select()`, or in `selectMediumGame()` / `selectBigGame()` if the game must be left out of the smallest builds (see the memory tiers below). Its classes then need the matching `(:mediumGames)` or `(:bigGames)` annotation.
- Annotate every class of the game with `:extendedCode` (merged into any existing annotation, e.g. `(:bigGames :extendedCode)`) so its code is paged in on demand instead of sitting in the heap on API 5.1+ devices.
- Every game must work with buttons (`onKey`), not only touch. Add the games' ids to the grid/list in `CustomMainMenuView` only through the tier lists (`MEDIUM_GAMES`, `BIG_GAMES`, `HEAVY_GAMES`, `GYRO_GAMES`), which must match the annotations.
- Memory tiers (`monkey.jungle`): `(:bigGames)` is left out of every 128KB-or-smaller build, `(:mediumGames)` only of the 96KB watches (Descent G1, Instinct 2 family), `(:heavyGames)` only of the lowest-memory ones. A device that is over its limit fails the export with "exceeds the memory limit", so check a 128KB and a 96KB device after adding code.
- Use `GameMenu.open()` for its settings menu instead of adding menu resources or menu delegate classes.
- Keep the default order based first on immediate fun and replay value for a new user. Lower indices appear earlier.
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
17. Word Rush
18. Flappy Bird
19. Dino Runner
20. Sky Jump
21. Catch
22. Tilt Maze
23. 15 Puzzle
24. Lights Out
25. Pong
26. Snake
27. Simon
28. Balance Ball
29. Reversi
30. Checkers
31. Chess
32. Tic-Tac-Toe

If the new game is more appealing to a new user than an existing entry, adjust the priorities of the affected games so the order remains intentional.

