# Checkpoint (working title)

Single-player 2D game for Steam: document inspection in the style of *Papers, Please* plus management simulation. On-screen title: 노에라 인력 사무소.

**How we build:** the user picks one small piece at a time and describes it. Build only that piece, test it, show it working, then stop for the user's go-ahead. The design notes in the user's separate desk tools (`fantasy-agency/`) are not a build spec. Ask the user about anything undecided.

**Built so far:**
- **Main menu** (`scenes/main_menu.tscn`): New Game and Quit work. Continue and Settings are shown disabled.
- **Morning intake screen** (`scenes/gameplay.tscn`, plan steps A1, B1, B2): New Game opens day 1's 오전 접수 심사. Layout 안 B with placeholder boxes: the booth (`BoothArea`, left: the called worker `WorkerPortrait` and the bell `CallBell`), the icon row (`StatusBar`: waiting workers left, slots right) and `DeskArea` (calendar `DateCalendar`, approval `CounterIcons`, the notebook and the called worker's documents in `DeskDocs`) on the right, `FeedbackBar` along the bottom. No numbers on screen; reputation is hidden. Documents (`scenes/desk_document.gd`, nodes `ApplicationDoc`, `IdCardDoc`, `PermitDoc`) are dragged with the mouse; where they rest is `state.desk` (centres in desk pixels, bottom first), changed by the `move_document` action. They may hang off the desk's edge, cut off there (`DeskDocs` clips), as long as `Sim.KEEP_ON_DESK` pixels across and down stay on it. The notebook of basic rules (`scenes/desk_notebook.gd`, node `Notebook`, buttons `NotebookClose`, `NotebookPrev`, `NotebookNext`) is kept small in `NotebookTray` at the desk's edge; dragged out (`move_document`) it is in `state.desk` as `Sim.NOTEBOOK` and stays when workers come and go. `state.notebook` holds its place (tray or desk), whether it is open, and its page (`open_notebook`, `turn_notebook_page`, `close_notebook`, `store_notebook`). The tools (`scenes/desk_stamps.gd`, `StampTray`) lie on the desk beside `NotebookTray`, drawn over the papers: `StampApprove`, `StampDeny` and `QuillButton`. Clicking one lifts it out of its place (each has a `Body`) onto the cursor, and it always returns to that place: a stamp in hand (`HeldStamp`) shows the mark it will leave under the cursor, and a click on the application (`GameData.STAMPED_DOCUMENT`, which every worker has and always hands in) stamps it there (`stamp` action with `x`, `y` from the application's centre). The application has a fixed size (`Sim.APPLICATION_SIZE`) with a stamp box near its bottom (`StampBox`, `Sim.STAMP_BOX`); a stamp counts only if at least `balance.csv`'s `stamp_min_overlap_percent` of its mark lies in the box (`Sim.stamp_hits_box`); a click on the application short of that only shakes the held stamp, which stays in hand. Every mark stays in `state.stamps`; the last stamp is the verdict (`state.stamp`). On screen (`StampMark0`, ...) only the latest keeps its colour: older marks turn grey and fade a step with each later stamp (`DeskDocument.OLD_STAMP_ALPHA`, three steps), then are no longer drawn. A denial needs evidence (증거 짚기): `QuillButton` picks up the quill (`HeldQuill`, its nib at the cursor); click two spots (a field's line on a paper, a line in the scroll, the calendar `DateCalendar`, or the notebook open at its permit origins page or a rule line) and the pair is the `point_out` action. A rule's two spots are `GameData.evidence(rule)` (`same`: its two fields; `not_expired`: the date and `GameData.CALENDAR_SPOT`; `permit_origin`: the origin and `GameData.NOTEBOOK_SPOT`; `all_present`: the worker's line saying so and the rule's notebook line, so that rule must have one). A pair showing a rule the worker really broke goes into `state.findings` (a red line flashes, and `Findings` on the application lists the reasons); otherwise nothing changes, the second spot is framed too (`QuillMark1`, `QuillMark2`), the quill shakes (`QuillShake`) and both frames go. After any pair the quill goes back to the tray. A click on no spot (a paper's margin, the desk) only shakes the quill (its "shakes" meta counts), which stays in hand with its first spot. A denial is right only with a finding; its reason is the first finding's. Handing over (`hand_over` action, `to`: `officer` or `worker`): holding an application stamped approve at the desk's right (`Gameplay.OFFICER_SLOT`) brings the officer's arm in diagonally from the bottom right corner (`OfficerArm`, `OfficerHand`, placeholder boxes), near the hand (`OFFICER_HAND_AT`) it snaps on (`OFFICER_SNAP`), and let go there it is taken; a denied one held frames `BoothArea` (`BoothHint`), over it the paper is shown small (`BoothPaper`, `HELD_SCALE`, the real one stays clipped on the desk), and let go with the cursor there it goes back to the worker, and any other application there shakes and stays. The other papers go back with the worker. The answer (`state.reply`: `approved_ok`, `approved_wrong` with `state.reply_reasons`, `denied`) shows on `FeedbackLine` until the next call. Missing documents are not a sticker: `AskButton` in the booth (서류 요청, `ask_documents`) asks the worker. One who forgot a document, any one but the application (`held` on the worker, `balance.csv` `forgot_percent`) hands it over; forgetting never changes the verdict, since `answer` always counts every document they have, so a qualified worker approved without asking is a correct approval (a problem only on the forgotten paper needs asking before a denial can show it); one without it says so (`reply.lacks`) and stays; asking when nothing is missing, or asking one without it again, costs `ask_patience_seconds`. The scroll (두루마리, `scenes/desk_scroll.gd`, node `Scroll`, its head `ScrollHead`, lines `ScrollLine0`, ...) holds everything said at the counter with the called worker, the player's questions too (`state.dialogue`, locale keys). Only its head shows at the desk's bottom edge beside the quill; dragged out (`move_document`, `Sim.SCROLL`, x and y the middle of its head) it shows all its lines and may run off the desk, pulled up to read as far as `KEEP_ON_DESK` allows; its head brought back to its place stores it (`store_scroll`), and it goes back and starts empty when the worker goes. A new line out of sight wiggles the head. Missing documents are shown like any other denial: the `reply.lacks` line and the notebook's documents line (`GameData.SCROLL_SPOT`, `GameData.NOTEBOOK_LINE_SPOT`). Patience shows only as a stage (`Sim.patience_stage`): `PatienceMark` by the face and a line on `FeedbackLine` (placeholders until there are faces). A worker going sinks out of the booth (`WorkerLeaving`), an angry one (`state.reply` `left`) shakes first. The reply (`state.reply`) shows on `FeedbackLine` until the next call (placeholder lines `reply.*` in `locale/ui.csv`). Ringing the bell plays a hand-over animation; `finish_animations()` on the gameplay scene jumps to the resting picture, and command-line screenshots call it. When the work is over (`phase` `intake_over`) `CloseBoothButton` (`close_booth`, a placeholder for a lever) closes the booth and the afternoon begins (`afternoon`, 오후 인력 배치, plan `docs/plans/04-오후-인력-배치.md`): `AfternoonScreen` covers the whole screen: the village map with places for buildings (`MapLots`, `MapLot0`, ... at `Gameplay.MAP_LOTS`, `GameData.LOT_COUNT` of them, placeholder boxes), each an empty lot or showing the mission there (`state.missions`, copied from `data/missions.csv` at a new game, progress kept from day to day): its `Name`, `State` and progress `Bar`, by `Sim.mission_stage` (`open`, `building`, `done`; the lot's "stage" meta), today's staff (`state.hired`) held like a hand of cards along the bottom left (`StaffCards` in `STAFF_TRAY`, `StaffCard0`, ... with `Name`, `Species`, `Origin`; `StaffNone` when there are none): upright, overlapping, only their names showing above the screen's bottom edge, the tops in an arc (`_hand_spot`; no tilting, which would break the pixels); the cursor over one pulls it up in front, a little larger (`STAFF_CARD`), all of it showing (its "pulled" meta). A card is dragged (carried as `StaffDragged`, the place it would go to framed) onto a mission that isn't built to send the worker there (`assign` action, `state.dispatch`, cleared each day); they then show as a mark with their first letter under that place (`Crew`, `CrewMark0`, ...), which shows the same larger card above it (`StaffZoom`, `StaffCardLarge`) and is dragged to another mission or back to the strip (`unassign`); let go anywhere else, nothing changes. Each place's bar shows the progress its crew will add in a paler part (`Expect`, `Sim.expected_progress`: `balance.csv` `work_per_worker` each for now). `EndAfternoonButton` first fills those bars one after another in the missions' order (`_play_work`, `WORK_FILL_TIME`, `WORK_PAUSE`; `WorkCover` blocks the mouse meanwhile; a mission it finishes turns built), then calls `end_afternoon`, which adds the progress (past the work needed is lost), notes it in `state.work_done` (cleared each day; the report's "오늘의 공사" lines) and brings the report (`report`); with nobody sent the report comes at once, and `finish_animations()` skips the filling: `ReportClip`, the bare desk, covers the whole screen, and the 하루 끝 알림 (`scenes/desk_report.gd`, `DayReport`, from `Sim.day_report`: the day's work in numbers, the slots, the reputation in words, the new staff) lies on it as one long sheet, pulled up and down by hand or the wheel; `NextDayButton` at its end (`next_day`, later a signature) opens the next morning. ESC opens the pause menu (`scenes/pause_menu.gd`, `PauseMenu`, buttons `PauseResume`, `PauseToMenu`, then `PauseLeave`, `PauseStay`): it covers the screen and stops the clock (`Game.paused`, put back as it was on closing), puts down a held tool, and being open is not in the state. The rects are `AREAS` in `scenes/gameplay.gd`. The plan and the user's decisions are in `docs/plans/01-오전-접수-심사-프로토타입.md`.
- **Art:** the user generates images with their own tool. Build with placeholder boxes first, then hand the user an image-generation prompt for each asset (exact pixel size, transparency, shared style). Prompts, the style and the list of AI-generated assets (for Steam's disclosure) live in `docs/art/prompts.md`.
- **Tuning data** (`data/*.csv`, decided by the user): numbers the user tweaks by hand live in CSV files, not in code. See "Tuning data" below.
- **Data Desk** (`Start Data Desk.bat`, `tools/data_desk/`; plan `docs/plans/03-데이터-편집-도구.md`, steps T1–T3 built): a local page for reading and editing `data/*.csv` and `locale/*.csv` together, in Python's standard library. It edits only cells and keeps every other line byte for byte; a save that fails the game's check (`gd.py check-data`) is undone. Ids can't be changed in it. **When a data table or column is added or changed, update `tools/data_desk/schema.json`** (`gd.py test` fails otherwise).

- **Engine:** Godot 4.7.x, the standard build (not .NET). Typed GDScript only. Use Godot 4 APIs, never Godot 3 ones (`await` not `yield`, `FileAccess` not `File`, and so on).
- **Rendering:** Compatibility renderer, 640×360 pixel-art base resolution (decided by the user), `viewport` stretch with integer scaling, nearest-neighbour filtering, 2D pixel snapping.
- **Font:** Galmuri (SIL OFL 1.1, license in `assets/fonts/galmuri/LICENSE.txt`; the OFL notice must go in the game's credits). `Galmuri11.ttf` is the default via `ui/theme.tres` at size 12; `Galmuri11-Bold.ttf` is for titles. Use only multiples of 12 (12, 24, 36) so glyphs stay on the pixel grid. Font imports use antialiasing 0, hinting 0, subpixel positioning 0. Keep those settings for any new font. `.woff2` doesn't load in this Godot build, so use `.ttf`.

## Layout

| Path | What |
|---|---|
| `core/` | Simulation. `GameState` (all state as data), `Sim` (rules), `Actions` (named player actions), `Snapshot` (file format), `GameData` (reads `data/*.csv`), `Locale` (reads `locale/*.csv`: the text shown on screen, by language), `Inspection` (applies the basic rules to a worker's documents), `WorkerGen` (makes the day's queue of workers). No nodes. |
| `data/` | Tuning values as CSV, edited by the user. |
| `locale/` | Text shown on screen, one row per text and one column per language (`key,ko,en,...,note`), edited by the user. |
| `docs/plans/` | Build plans with the user's answers to open questions. |
| `autoload/game.gd` | `Game` singleton: the live state, `do_action()`, the clock, the action log, snapshot loading. |
| `autoload/app.gd` | `App` singleton: which top-level screen shows (`goto("menu" \| "gameplay")`, `start_new_game()`, `quit_game()`). |
| `autoload/boot.gd` | Startup. Loads `dev/` tooling in debug builds only. |
| `scenes/` | Screens: `main_menu` (the main scene) and `gameplay`. They read `Game.state` and call `Game.do_action()` or `App`. |
| `ui/theme.tres` | Project-wide theme: font, button styles. |
| `assets/` | Fonts and art. |
| `scenarios/` | Named game states as JSON, for reproducing moments in the game. |
| `dev/` | Dev command-line flags, the debug bridge and screenshots. Debug builds only. |
| `tests/` | Headless unit tests (`test_*.gd`, no autoloads or scenes) and `tests/ui/` UI tests (inside the real game, clicking real buttons). |
| `tools/gd.py` | Command-line helper for running and driving the game. |
| `tools/data_desk/` | The Data Desk: `server.py`, `desk_core.py` (files), `schema.json` (how the tables connect), `public/` (the page), `test_desk.py`. |
| `out/` | Screenshots, dumps, logs. Git-ignored and ignored by Godot (`.gdignore`). |

## Architecture rules (these keep snapshots and replays working)

1. **All state lives in `GameState`, as JSON-friendly data.** Every variable on it that doesn't start with `_` is saved automatically. Nodes never hold game state that matters, and that includes which part of the day is showing (`state.phase`).
2. **State changes only through actions.** UI, tests, scenarios and the bridge all call `Game.do_action(type, args)`. Add new player verbs as `act_<name>` in `core/actions.gd`, with the rules in `core/sim.gd`. An action validates first and returns `Sim.fail(msg)` without changing anything if it's refused.
3. **Keep it deterministic.** Randomness comes only from `state.roll()`, `state.chance()` and `state.pick()`. Time moves only in ticks of 0.1 s (`Sim.TICKS_PER_SECOND`; `wait` action, or `Game.tick()`). Never use `randi()`, `randf()`, `Time` or `delta` inside rules.
4. **Make visuals a function of state.** A scene must look right if it's built fresh from `Game.state` (refresh when `state_changed` fires). Transient animations are fine, but the resting picture comes from state.
5. **Give clickable nodes stable, unique names** (`ApproveButton`, `PassportDoc`) so the bridge can find them.
6. **When the state's shape changes**, bump `GameState.FORMAT` and migrate in `Snapshot.base_state()`. Player saves use the same snapshot format (`Game.make_snapshot()` into `user://saves/`). `Snapshot.OLDEST_FORMAT` (11) is the oldest format that loads; older files were not migrated (the game was unreleased).
7. **The state holds ids, never text shown on screen.** Names, origins, species and reasons are stored as ids into `data/*.csv` (a name is `{"given", "family"}` name-part ids, plus `"typo": {"part", "seed"}` when misspelt; `GameData.name_text()` makes the typo from the seed, by the writing of the language shown: a Hangul vowel, or a Latin vowel). Look up what to show with `GameData.field_text()`, `name_text()`, `origin_name()`, `species_name()`, `reason_name()`. Every data table row has an id that never changes, so rows can be renamed or translated without breaking saves; a save pointing at a deleted row is refused (`Snapshot.missing_ids()`). `tests/test_state_ids.gd` fails if any Korean text reaches the state. See `docs/plans/02-다국어-지원.md`.
8. **Text shown on screen comes from `locale/*.csv`, by key.** A scene node holds the key as its text (`menu.new_game`), and Godot shows the translation; code calls `Locale.text("doc.valid_until", {"date": ...})`. Never write Korean (or any language) into scenes or scripts; `tests/test_locale.gd` fails on Korean in `scenes/` or `autoload/` and on a key missing from `locale/`. Put the text in `locale/ui.csv` with its Korean and a temporary English (`note`: en 임시 번역). Text built in code must be built again when the language changes (`NOTIFICATION_TRANSLATION_CHANGED`; see `_relabel()` in `scenes/gameplay.gd`). The words for data rows (documents, fields, reasons, origins, species, names, the notebook) are in `locale/` too, keyed by the row's id (`GameData.TEXT_KEYS`: `origin.philonia`, `reason.name_mismatch`); `GameData` looks them up when asked, so they follow the language. `tests/test_locale.gd` also fails on Korean in `data/*.csv` outside `note` columns.

## Working loop for Claude

```bash
python tools/gd.py test                         # Data Desk, unit and UI tests, headless (FILTER optional)
python tools/gd.py check-data                   # the game's own checks on data/*.csv and locale/*.csv
python tools/gd.py shot                         # screenshot of the main menu -> out/screenshots/menu.png
python tools/gd.py shot new_game                # screenshot of a scenario -> out/screenshots/new_game.png
python tools/gd.py shot new_game -a wait:ticks=5 --scale 2
python tools/gd.py shot new_game --lang en        # in English; --lang pseudo finds text that overflows
python tools/gd.py state new_game --path counter
python tools/gd.py start new_game               # run the game in the background, clock paused, bridge on :7777
python tools/gd.py cmd tree                     # scene tree with rects, text and visibility
python tools/gd.py cmd click node=NewGameButton
python tools/gd.py cmd reload_data              # reread data/*.csv and locale/*.csv, restart today (F5 in a debug build)
python tools/gd.py cmd lang language=en          # show the running game in English
python tools/gd.py act wait ticks=5
python tools/gd.py act next_day                 # after the intake is over: open the next morning
python tools/gd.py cmd screenshot scale=2       # prints SCREENSHOT <path>; open it with Read
python tools/gd.py cmd save path=scenarios/my_case.json name="My case"
python tools/gd.py stop
```

1. **Reproduce first.** Find or write a scenario for the moment you're changing. Name it after the situation, like `day5_forged_seal.json`.
2. **Look at it.** Run `shot`, then Read the PNG.
3. **Change the code, then shot again** and compare.
4. **Run `test` before finishing.** Add a unit test for any new rule and a UI test (`tests/ui/test_*.gd`, extending `_ui_suite.gd`, using `click()`, `node()` and `expect_screen()`) for any new screen or button. Every scenario in `scenarios/` is loaded by `test_every_scenario_loads`.
5. **For bugs found while playing:** run `cmd replay path=scenarios/bug_x.json` to save the run as a replayable scenario.

**After adding or renaming a `class_name` script or an asset**, Godot needs an import pass. `gd.py` does this automatically whenever project files are newer than the last import. To force one, run `gd.py import`.

**Screenshots need a window,** because `--headless` has no renderer. A window briefly appears for each `shot`.

## Dev command-line flags (debug builds, after `--`)

| Flag | Effect |
|---|---|
| `--scenario=NAME\|PATH` | Load `scenarios/NAME.json` or a JSON path. Without it, a new game starts. |
| `--screen=menu\|gameplay` | Screen to show. Default: `gameplay` when `--scenario`, `--seed`, `--action` or `--ticks` is given, otherwise `menu`. |
| `--test-ui[=FILTER]` | Run the UI tests and exit (use with `--headless`). |
| `--seed=N` | Seed for the new game, or override the scenario's seed. |
| `--paused` | Stop the clock. Time then moves only through actions or ticks. |
| `--lang=ko\|en\|pseudo` | Language to show. Default: the system's, or Korean. `pseudo` is the Korean, longer and bracketed, for finding text that overflows. UI tests always run in Korean. |
| `--action=TYPE[:k=v,...]` | Apply an action. Repeatable, applied in order. Example: `--action=wait:ticks=5`. |
| `--ticks=N` | Advance N ticks after the actions. |
| `--settle-frames=N` | Frames to wait before capturing (default 2). |
| `--screenshot=PATH` | Save a PNG of the game view and print `SCREENSHOT <path>`. |
| `--shot-scale=N` | Nearest-neighbour upscale for the screenshot. |
| `--dump-state=PATH\|-` | Write the state as a snapshot (`-` prints it). |
| `--quit` | Exit when done. Exit code 1 if any step failed. |
| `--no-bridge` | Don't start the debug bridge. |
| `--bridge-port=N` | Bridge port (default 7777). |

Relative paths are relative to the project folder.

## Debug bridge commands (`gd.py cmd NAME key=value ...`)

Values are parsed as JSON when possible, so `ticks=30` is a number and `fields={"reputation":-3}` is an object.

| Command | Args |
|---|---|
| `help` | none; lists commands and actions |
| `ping` | none; includes the current `screen` |
| `goto` | `screen` (`menu` or `gameplay`); switches screens without touching the state |
| `state` | `path` (optional), e.g. `counter` |
| `set` | `fields` object; writes state directly, not as an action, and restarts the replay log |
| `action` | `type`, `args` (or use `gd.py act TYPE k=v`) |
| `tick` | `ticks` |
| `pause` / `resume` | none |
| `load` | `scenario` (name or path) or `snapshot` object; `seed` optional; then shows gameplay |
| `save` | `path`, `name`, `description`; saves the current state |
| `replay` | `path`; saves the start state plus every action since |
| `screenshot` | `path`, `scale`, `node` (crop to that Control) |
| `tree` | `root`, `depth` |
| `node` | `path`, `props` list |
| `click` | `node`, or `x`/`y` in game pixels; `button=right` optional |
| `drag` | `from`, `to` (node name or `[x,y]`), `steps` |
| `key` | `key` (e.g. `Enter`) or `action` (an InputMap action) |
| `wait` | `frames` |
| `eval` | `expr`; GDScript expression with `Game`, `Sim`, `tree` and `scene` available |
| `reload_data` | none; rereads `data/*.csv` and `locale/*.csv` and restarts today with the new values (F5 does the same) |
| `reload_texts` | none; rereads `locale/*.csv` only, and the game goes on where it is |
| `lang` | `language` (`ko`, `en`, `pseudo`); none: says which is shown |
| `quit` | none |

The bridge listens on 127.0.0.1 only, and only in debug builds.

## Screen text (`locale/*.csv`)

`Locale` reads every CSV in `locale/`: `ui.csv` (menus, buttons, formats), `content.csv` (the words for data rows: `document.*`, `field.*`, `reason.*`, `origin.*`, `species.*`, `notebook_page.<n>`, `notebook_rule.*`) and `names.csv` (`name.*`, the name parts). Columns: `key,ko,en,...,note`. Every id in `data/` needs its key here, or loading `data/` fails and names the key to add. Keys look like `area.name` (`menu.new_game`, `doc.valid_until`). Korean is the original and must be filled in; an empty cell in another language shows the Korean and is listed as missing, not an error. Placeholders like `{date}` must be the same in every language, in any order. On an error the old texts stay in use and the line is reported. F5 rereads them. Each CSV here needs a `.csv.import` with `importer="keep"`, like `data/`.

## Tuning data (`data/*.csv`)

The user edits these in Excel ("CSV UTF-8"), Google Sheets or a text editor. `GameData` reads and validates them; on an error it keeps the old values and reports the line.

- `days.csv`: `day,slots,counter,visitors_min,visitors_max,unqualified_min,unqualified_max,early_unqualified,note`. A day without a row uses the closest earlier row. `Sim.roll_visitors` rolls the unqualified count, then the visitors, never leaving fewer qualified workers than slots; low reputation then takes qualified workers away. At least `early_unqualified` unqualified workers (as many as there are, if fewer) come before the qualified worker who would fill the last slot; the order is otherwise random (`WorkerGen.make_queue`).
- `balance.csv`: `key,value,note`. Every key must be listed in `GameData.BALANCE_KEYS`. It includes the in-world calendar: day 1 is 312년 4월 10일.
- `documents.csv`: one row per document field (`document,field,type`). Types (`GameData.FIELD_TYPES`): `text`, `name`, `species`, `origin`, `date`. A name, species or origin field holds ids; a date is a game day number shown with `GameData.date_text()`.
- `notebook.csv`: the notebook's pages: `page,shows`, where `shows` is `rules` or `permit_origins` (`GameData.NOTEBOOK_SHOWS`).
- `notebook_rules.csv`: the notebook's lines about the basic rules: `id` (the words are `notebook_rule.<id>` in `locale/`). The notebook lists each line that some rule points at (`GameData.notebook_lines(rules)`), once, in this file's order. A line no rule points at is allowed and not shown.
- `rules.csv`: the basic rules (기본 규칙): `rule,check,field_a,field_b,requires,reason,notebook`. `notebook` is the id of the rule's line in `notebook_rules.csv`; several rules can share one (both expiry rules point at "every document must be in date"), and an empty cell leaves the rule out of the notebook (common sense, like matching names). Fields are `document.field`. A rule is skipped when a document it reads (its fields, plus the space-separated `requires`) wasn't handed in; then only "서류 미비" applies. Checks the code knows are in `GameData.CHECKS`. Each rule's `reason` is a denial reason id from `reasons.csv`; several rules may share one. "사유 없음" is not in the list: a denial handed over with no reason picked counts as 사유 없음.
- `reasons.csv`: `id`: the denial reasons the player picks from, in list order.
- `origins.csv`: `id,permit` (yes/no). The origin names are placeholders.
- `problems.csv`: `rule,weight`: how often an unqualified worker breaks each rule.
- `names.csv` (`id,part`, part is given or family) and `species.csv` (`id`): placeholder pools for generated workers.
- `missions.csv`: the afternoon's missions (임무): `id,lot,work`. `lot` is the place on the village map (0 to `GameData.LOT_COUNT` - 1, one mission each), `work` the progress needed to finish it. The name is `mission.<id>` in `locale/`. Copied into the state when a new game starts.
- `balance.csv` also holds the generator's ranges and percentages (valid and expired days, name typos, missing documents, two problems).
- `balance.csv`'s `reputation_*` keys: start (the baseline), limits, the drop per wrong denial or leaving, the recovery after a day with neither, and how many points below the baseline cost one qualified worker the next day (`Sim.lost_visitors`).

Rules read the data only when a day starts and copy the values into `GameState`, so snapshots and replays don't change when the files do. Each new value goes in a CSV (with a `note` saying it is temporary) rather than a constant in code. The `.csv.import` files use `importer="keep"` so Godot doesn't treat the CSVs as translations; copy one for any new CSV.

## Snapshot / scenario / replay format

All three share one format, documented at the top of `core/snapshot.gd`: `seed`, then optional `state` overrides, then optional `actions`. A scenario can be just a seed plus a few overrides and actions. Prefer actions over hand-written state where you can, because they stay valid when internals change.

## Conventions

- Tabs in `.gd`, `.tscn` and `.json` files. Use static types (`var x: int`, `:=`, typed returns).
- Use `class_name` for `core/` scripts. Don't use it in `dev/` (those are preloaded), so release builds don't reference missing classes.
- Commit the `*.uid` files Godot creates next to scripts and resources. Never commit `.godot/` or `out/`.
- **Release export:** in the export preset, set the resource exclude filter to `dev/*, tests/*, scenarios/*, tools/*, out/*`.

## Gotchas

- JSON has no integers. `Snapshot.normalize()` turns whole-number floats back into ints, so always load through `Snapshot.read()`.
- `rng_state` is stored as a String, because 64-bit values don't survive as JSON numbers.
- Tests and the import pass run `--headless`, so screenshots don't work there.
