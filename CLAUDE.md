# Checkpoint (working title)

Single-player 2D game for Steam: document inspection in the style of *Papers, Please* plus management simulation. The code in the repo now is a placeholder vertical slice (a booth screen and an office screen). Its job is to prove the tooling below works. It is not the real design.

- **Engine:** Godot 4.7.x, the standard build (not .NET). Typed GDScript only. Use Godot 4 APIs, never Godot 3 ones (`await` not `yield`, `FileAccess` not `File`, and so on).
- **Rendering:** Compatibility renderer, 640×360 base resolution, `viewport` stretch with integer scaling, nearest-neighbour filtering.

## Layout

| Path | What |
|---|---|
| `core/` | Simulation. `GameState` (all state as data), `Sim` (rules), `Actions` (named player actions), `Snapshot` (file format). No nodes. |
| `autoload/game.gd` | `Game` singleton: the live state, `do_action()`, the clock, the action log, snapshot loading. |
| `autoload/boot.gd` | Startup. Loads `dev/` tooling in debug builds only. |
| `scenes/` | UI. Reads `Game.state`, calls `Game.do_action()`. |
| `scenarios/` | Named game states as JSON, for reproducing moments in the game. |
| `dev/` | Dev command-line flags, the debug bridge and screenshots. Debug builds only. |
| `tests/` | Headless tests (`test_*.gd`). |
| `tools/gd.py` | Command-line helper for running and driving the game. |
| `out/` | Screenshots, dumps, logs. Git-ignored and ignored by Godot (`.gdignore`). |

## Architecture rules (these keep snapshots and replays working)

1. **All state lives in `GameState`, as JSON-friendly data.** Every variable on it that doesn't start with `_` is saved automatically. Nodes never hold game state that matters, and that includes which screen is showing (`state.screen`).
2. **State changes only through actions.** UI, tests, scenarios and the bridge all call `Game.do_action(type, args)`. Add new player verbs as `act_<name>` in `core/actions.gd`, with the rules in `core/sim.gd`. An action validates first and returns `Sim.fail(msg)` without changing anything if it's refused.
3. **Keep it deterministic.** Randomness comes only from `state.roll()`, `state.chance()` and `state.pick()`. Time moves only in ticks (`wait` action, or `Game.tick()`). Never use `randi()`, `randf()`, `Time` or `delta` inside rules.
4. **Make visuals a function of state.** A scene must look right if it's built fresh from `Game.state` (refresh when `state_changed` fires). Transient animations are fine, but the resting picture comes from state.
5. **Give clickable nodes stable, unique names** (`ApproveButton`, `PassportDoc`) so the bridge can find them.
6. **When the state's shape changes**, bump `GameState.FORMAT` and migrate in `Snapshot.base_state()`. Player saves use the same snapshot format (`Game.make_snapshot()` into `user://saves/`).

## Working loop for Claude

```bash
python tools/gd.py test                         # rules and snapshot tests, headless
python tools/gd.py shot day3_office             # screenshot of a scenario -> out/screenshots/day3_office.png
python tools/gd.py shot new_game -a deny -a goto:screen=office --scale 2
python tools/gd.py state shift_ending --path queue/0
python tools/gd.py start day3_office            # run the game in the background, clock paused, bridge on :7777
python tools/gd.py cmd tree                     # scene tree with rects, text and visibility
python tools/gd.py cmd click node=EndDayButton
python tools/gd.py act hire role=guard
python tools/gd.py cmd screenshot scale=2       # prints SCREENSHOT <path>; open it with Read
python tools/gd.py cmd save path=scenarios/my_case.json name="My case"
python tools/gd.py stop
```

1. **Reproduce first.** Find or write a scenario for the moment you're changing. Name it after the situation, like `day5_forged_seal.json`.
2. **Look at it.** Run `shot`, then Read the PNG.
3. **Change the code, then shot again** and compare.
4. **Run `test` before finishing.** Add a test for any new rule. Every scenario in `scenarios/` is loaded by `test_every_scenario_loads`.
5. **For bugs found while playing:** run `cmd replay path=scenarios/bug_x.json` to save the run as a replayable scenario.

**After adding or renaming a `class_name` script or an asset**, Godot needs an import pass. `gd.py` does this automatically whenever project files are newer than the last import. To force one, run `gd.py import`.

**Screenshots need a window,** because `--headless` has no renderer. A window briefly appears for each `shot`.

## Dev command-line flags (debug builds, after `--`)

| Flag | Effect |
|---|---|
| `--scenario=NAME\|PATH` | Load `scenarios/NAME.json` or a JSON path. Without it, a new game starts. |
| `--seed=N` | Seed for the new game, or override the scenario's seed. |
| `--paused` | Stop the clock. Time then moves only through actions or ticks. |
| `--action=TYPE[:k=v,...]` | Apply an action. Repeatable, applied in order. Example: `--action=hire:role=clerk`. |
| `--ticks=N` | Advance N in-game minutes after the actions. |
| `--settle-frames=N` | Frames to wait before capturing (default 2). |
| `--screenshot=PATH` | Save a PNG of the game view and print `SCREENSHOT <path>`. |
| `--shot-scale=N` | Nearest-neighbour upscale for the screenshot. |
| `--dump-state=PATH\|-` | Write the state as a snapshot (`-` prints it). |
| `--quit` | Exit when done. Exit code 1 if any step failed. |
| `--no-bridge` | Don't start the debug bridge. |
| `--bridge-port=N` | Bridge port (default 7777). |

Relative paths are relative to the project folder.

## Debug bridge commands (`gd.py cmd NAME key=value ...`)

Values are parsed as JSON when possible, so `ticks=30` is a number and `fields={"money":500}` is an object.

| Command | Args |
|---|---|
| `help` | none; lists commands and actions |
| `ping` | none |
| `state` | `path` (optional), e.g. `queue/0/name` |
| `set` | `fields` object; writes state directly, not as an action, and restarts the replay log |
| `action` | `type`, `args` (or use `gd.py act TYPE k=v`) |
| `tick` | `ticks` |
| `pause` / `resume` | none |
| `load` | `scenario` (name or path) or `snapshot` object; `seed` optional |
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
| `quit` | none |

The bridge listens on 127.0.0.1 only, and only in debug builds.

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
