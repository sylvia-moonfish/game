---
summary: Reference for driving the game from the command line, every gd.py command, the dev flags after --, the debug bridge commands, scenarios and replays (with the afternoon's scenarios), and screenshots and baselines.
keywords: [gd.py, dev flags, debug bridge, screenshot, shot, baseline, --out, start_scenario, day1_afternoon_three_staff, day6_afternoon_one_built, day1_afternoon_twelve_staff, scenario, replay, snapshot, cmd, act, eval, reload_data, lang, port 7777, dev_tools.gd, 스크린샷, 시나리오, 브리지]
---
# Dev tools

`tools/gd.py` runs and drives the game. `dev/` holds the flags, the bridge and screenshots, loaded in debug builds only.

## gd.py
```bash
python tools/gd.py test                         # unit and UI tests, headless (FILTER optional; -v prints every line)
python tools/gd.py check-data                   # the game's own checks on data/*.csv and locale/*.csv
python tools/gd.py import                       # force Godot's import pass
python tools/gd.py shot                         # screenshot of the main menu -> out/screenshots/menu.png
python tools/gd.py shot new_game                # screenshot of a scenario -> out/screenshots/new_game.png
python tools/gd.py shot new_game -a wait:ticks=5 --scale 2
python tools/gd.py shot new_game --lang en      # in English; --lang pseudo finds text that overflows
python tools/gd.py state new_game --path counter
python tools/gd.py start new_game               # run the game in the background, clock paused, bridge on :7777
python tools/gd.py cmd tree                     # scene tree with rects, text and visibility
python tools/gd.py cmd click node=NewGameButton
python tools/gd.py cmd reload_data              # reread data/*.csv and locale/*.csv, restart today (F5 in a debug build)
python tools/gd.py cmd lang language=en         # show the running game in English
python tools/gd.py act wait ticks=5
python tools/gd.py act next_day                 # after the report: open the next morning
python tools/gd.py cmd screenshot scale=2       # prints SCREENSHOT <path>; open it with Read
python tools/gd.py cmd save path=scenarios/my_case.json name="My case"
python tools/gd.py stop
```

- `test` prints one count line for each suite, and for a suite that fails everything but the tests that passed. A FILTER that matches nothing in a suite leaves that suite out; matching nothing at all fails. `-v` echoes all Godot prints, with a line for each test.
- `gd.py` runs Godot's import pass by itself whenever project files are newer than the last import (needed after adding or renaming a `class_name` script or an asset).
- Screenshots need a window, because `--headless` has no renderer. A window briefly appears for each `shot`. Tests and the import pass run headless, so screenshots don't work there.
- `cmd reload_data` does not reload scripts. Restart the game (`stop`, `start`) after changing a script.
- `out/afternoon_play.json` (not in git) starts day 1's afternoon with five staff.

## Snapshots, scenarios, replays
All three share one format, documented at the top of `core/snapshot.gd`: `seed`, then optional `state` overrides, then optional `actions`. A scenario can be just a seed plus a few overrides and actions. Prefer actions over hand-written state, because they stay valid when internals change. Every scenario in `scenarios/` is loaded by `test_every_scenario_loads`.

The afternoon's scenarios:

| Scenario | The moment | Reached by |
|---|---|---|
| `day1_afternoon_three_staff` | Day 1's afternoon, three staff, nobody sent, no mission started. | Actions only. |
| `day6_afternoon_one_built` | Day 6's afternoon, three staff, nobody sent; the well built, the bridge one worker short of built, the storehouse untouched. | Actions only: five days of correct judgements and sending. |
| `day1_afternoon_twelve_staff` | Day 1's afternoon with twelve staff. | `state` written by hand; a day has three slots, so actions cannot take on twelve. |

- The mornings in them judge each worker correctly (approve, or point out the evidence and deny), so reputation stays where it starts. A change to `data/*.csv` or to how workers are made can shift what a seed gives; `tests/test_afternoon_scenarios.gd` then fails by name, and the action list has to be made again.
- A UI test starts at a scenario with `start_scenario(name)` in `tests/ui/_ui_suite.gd`: it loads the scenario as the running game, as the bridge's `load` does, and shows the gameplay screen.

For a bug found while playing: `cmd replay path=scenarios/bug_x.json` saves the run as a replayable scenario.

## Baseline screenshots
`shot NAME` overwrites `out/screenshots/NAME.png` each time. To compare a screen before and after a change that must not alter it, keep the before picture under another name with `--out`, then compare the files byte for byte:

```bash
python tools/gd.py shot day1_afternoon_three_staff --out out/screenshots/baseline_day1_afternoon_three_staff.png
python tools/gd.py shot day1_afternoon_three_staff
cmp out/screenshots/baseline_day1_afternoon_three_staff.png out/screenshots/day1_afternoon_three_staff.png
```

Two shots of the same scenario are identical. `out/` is not in git, so a lost baseline is made again from the commit before the change. The afternoon's baselines are `baseline_<scenario>.png` for its three scenarios.

## Dev flags (debug builds, after `--`)

| Flag | Effect |
|---|---|
| `--scenario=NAME\|PATH` | Load `scenarios/NAME.json` or a JSON path. Without it, a new game starts. |
| `--screen=menu\|gameplay` | Screen to show. Default: `gameplay` when `--scenario`, `--seed`, `--action` or `--ticks` is given, otherwise `menu`. |
| `--test-ui[=FILTER]` | Run the UI tests and exit (use with `--headless`). |
| `--seed=N` | Seed for the new game, or override the scenario's seed. |
| `--paused` | Stop the clock. Time then moves only through actions or ticks. |
| `--lang=ko\|en\|pseudo` | Language to show. Default: the system's, or Korean. |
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
Values are parsed as JSON when possible, so `ticks=30` is a number and `fields={"reputation":-3}` is an object. The bridge listens on 127.0.0.1 only, and only in debug builds.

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
