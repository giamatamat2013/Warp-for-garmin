# Project Instructions

## Save RAM, always

- Every change must use as little RAM as possible on the weak watches (below API 5.1, where all code sits in the heap), without changing how the app looks or works.
- Put heavy new features or games in a memory tier (`(:bigGames)`, `(:mediumGames)`, `(:heavyGames)`, `(:richGfx)`) so the weak watches don't pay for them, and mark them `:extendedCode`.
- Reuse the shared code (`Gfx`, `TextStack`, `GameMenu`, `Cards`, `HighScores`) instead of writing new helpers; don't add a class where a function will do (each class costs about 130 bytes of fixed overhead).
- Measured, no gain: `-O 3z` (67 bytes, and it breaks the fr55 build); merging identical string literals (the compiler already does it); one shared forwarding delegate instead of one per game (+313 bytes on instinct2s, the `has` forwarders cost more than the removed classes).
- After each change, compare `--build-stats 0` on `fr55`, `instinct2s` and `vivoactive` against the previous numbers.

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
4. 8 Ball
5. Solitaire
6. Memory Match
7. Pi Memory
8. Space Invaders
9. Blackjack
10. Whack-a-Mole
11. Fishing
12. Color Clash
13. Racing
14. Tennis
15. Gravity Flip
16. Asteroid Dodge
17. Road Hop
18. Bowling
19. Connect Four
20. DVD Bounce
21. Tetris
22. 2048
23. Minesweeper
24. Flappy Bird
25. Dino Runner
26. Sky Jump
27. Catch
28. Tilt Maze
29. 15 Puzzle
30. Lights Out
31. Pong
32. Snake
33. Simon
34. Balance Ball
35. Reversi
36. Checkers
37. Chess
38. Tic-Tac-Toe

If the new game is more appealing to a new user than an existing entry, adjust the priorities of the affected games so the order remains intentional.


## Public text (store description, review replies, release notes)

- Never write things like "tested only in the simulator".
- The store description (not only What's New) always keeps the line: "Got an idea? Leave it in a review and we'll try to add it!"

## Releasing a version

Store page: https://apps.garmin.com/apps/94f228ea-ffbc-4b1c-8e92-7d6d8568280b. Repo: `giamatamat2013/Warp-for-garmin`. Publish only when the user asks. Do the steps in this order.

1. **Check.** Build a 128KB, a 96KB and a 64KB watch (`fr55`, `instinct2s`, `vivoactive`) with `--build-stats 0` and keep each at or below about 70%. Run the unit tests (`-t`, then `monkeydo <prg> fenix7 /t`). Look at new screens in the simulator.
2. **Export** (developer key: `C:/Users/furst/code/garmin_unified_developer_key.der`; SDK path is in `%APPDATA%/Garmin/ConnectIQ/current-sdk.cfg`):
   `java -Xms1g -Dfile.encoding=UTF-8 -jar <sdk>bin/monkeybrains.jar -o bin/Warp-for-garmin-1.iq -f monkey.jungle -y <key> -e -r`
   Wait for `BUILD SUCCESSFUL` before touching the file.
3. **Commit and push** to `master`. The message ends with the version, e.g. `(v12.4)`, and `Closes #n` for finished issues.
4. **GitHub release** with the same version tag (every store version from v12.2 has one). Notes say what's new since the previous version. Attach only the per-device `.prg` files, zipped:
   extract the `.iq` into an empty folder with `C:/Windows/System32/tar.exe -xf`, run `python tools/pack_sideload.py <folder> Warp-vX.Y-sideload.zip`, then `gh release create vX.Y <zip>`.
   Never attach the `.iq`, the developer key or `debug.xml`, so nobody can upload the app to the store as their own.
5. **Upload to the store** in Chrome (the user's logged-in developer account): upload the new version, set the version number with the `v` prefix (e.g. `v13.1`, not `13.1`), What's New and the description, then "Upload and publish". The `.iq` is over the browser tool's 10MB upload limit, so ask the user to choose the file. The public page can take minutes to hours to show the new version; that is normal.
6. **Answer the reviews** (below), then close the finished GitHub issues.

## Review replies

- Answer every review that has text. Star-only ratings cannot be replied to.
- Replies are public and cannot be edited. Changing one means deleting it (the ⋮ menu) and publishing a new one; ask the user before deleting.
- Reviewers cannot answer a developer reply, so never ask them a question there. If more details are needed, ask them to tap "Contact Developer" on the store page and give their watch model and game.
- "Friend has more games" / "only a few games": weak watches don't get all the games because it is too heavy for them.
- Only promise what is in the published version or clearly in the next one. Check which watches actually get a new game before telling someone about it.
- Feedback emails are answered through the Gmail connector (`connectors` skill), not in Chrome.
- List all reviews: `https://apps.garmin.com/api/appsLibraryExternalServices/api/asw/apps/94f228ea-ffbc-4b1c-8e92-7d6d8568280b/reviews?pageSize=20&startPageIndex=0&sortType=CreatedDate&ascending=false`; use it to verify replies after publishing.
