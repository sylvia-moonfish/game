---
summary: The coding standards, read before touching any code. The nine architecture rules that keep snapshots and replays working, the working loop and its commands, what the folders hold, and the code conventions.
keywords: [standards, architecture, rules, conventions, working loop, pre-commit, hook, layout, GameState, actions, determinism, locale, data, tabs, class_name, uid, export, 코딩 스탠다드, 규칙]
---
# Coding standards

Godot 4.7 (standard build), typed GDScript, 640×360 pixel art. Engine settings, fonts and pitfalls: [[godot-notes]].

## Architecture rules

These keep snapshots and replays working. The decisions behind them are ADRs 0001 to 0006 in `docs/programmer/adr/`.

1. **All state lives in `GameState`, as JSON-friendly data.** Every variable on it that doesn't start with `_` is saved. Nodes never hold game state that matters, including which part of the day shows (`state.phase`).
2. **State changes only through actions.** UI, tests, scenarios and the bridge all call `Game.do_action(type, args)`. A new player verb is `act_<name>` in `core/actions.gd`, with the rules in `core/sim.gd`. An action validates first and returns `Sim.fail(msg)` without changing anything if it's refused.
3. **Keep it deterministic.** Randomness only from `state.roll()`, `state.chance()` and `state.pick()`. Time moves only in ticks of 0.1 s (`wait` action, or `Game.tick()`). Never `randi()`, `randf()`, `Time` or `delta` inside rules.
4. **Visuals are a function of state.** A scene must look right built fresh from `Game.state` (refresh on `state_changed`). Animations are transient; the resting picture comes from state.
5. **Clickable nodes have stable, unique names** (`ApproveButton`, `PassportDoc`) so the bridge and tests can find them.
6. **When the state's shape changes**, bump `GameState.FORMAT` and migrate in `Snapshot.base_state()`. Saves use the same snapshot format.
7. **The state holds ids, never text shown on screen.** Names, origins, species and reasons are ids into `data/*.csv`.
8. **Text shown on screen comes from `locale/*.csv`, by key.** Never write Korean (or any language) into scenes or scripts; tests fail on it.
9. **Numbers the user tunes live in `data/*.csv`**, not in code.

Details of 7 and 8: [[screen-text]]. Of 9: [[data-tables]]. How an action runs: [[core-flow]].

## Working loop

```bash
python tools/gd.py test                   # unit and UI tests, headless (FILTER optional); prints counts and failures only
python tools/gd.py check-data             # checks on data/*.csv and locale/*.csv
python tools/gd.py shot new_game          # screenshot of a scenario -> out/screenshots/new_game.png; Read it
python tools/gd.py start new_game         # run in the background, clock paused, bridge on :7777
python tools/gd.py cmd click node=NewGameButton
python tools/gd.py act wait ticks=5
python tools/gd.py stop
```

Every command, flag and bridge command: [[dev-tools]].

1. **Reproduce first.** Find or write a scenario for the moment you're changing, named after the situation (`day5_forged_seal.json`).
2. **Look at it.** `shot`, then Read the PNG. Change the code, shot again, compare.
3. **Test before finishing.** A unit test for any new rule; a UI test for any new screen or button.
4. **Write it down.** Update the pages in `docs/programmer/` that the change touches.

A commit runs `tools/hooks/pre-commit` first: `kb.py check`, and unless only docs and Markdown are staged, `check-data` and the whole test suite. A failure refuses the commit. Turn it on once per clone: `git config core.hooksPath tools/hooks`.

## Layout

What listing the folders doesn't show:

- `dev/` (dev flags, the debug bridge, screenshots) is loaded in debug builds only.
- `data/` (tuning values) and `locale/` (text shown on screen) are CSV files the user edits by hand. The numbers are the designer's and the words are the writer's; the code only reads them, by id and by key.
- `out/` (screenshots, dumps, logs, drafts) is git-ignored and ignored by Godot.
- `scenes/`, `core/` and `tests/` each have a short `CLAUDE.md` that is loaded when you work there and points at the right pages.

## Conventions

- Tabs in `.gd`, `.tscn` and `.json` files; four spaces in `.py`. Static types (`var x: int`, `:=`, typed returns).
- `class_name` for `core/` scripts; never in `dev/` (those are preloaded), so release builds don't reference missing classes.
- Commit the `*.uid` files Godot creates. Never commit `.godot/` or `out/`. `export_presets.cfg` stays untracked.
- **Release export:** the export preset's resource exclude filter is `dev/*, tests/*, scenarios/*, tools/*, out/*, docs/*`.
- Images start as placeholder boxes. The prompt for each real image is the designer's to write; the code only takes the finished file.

## Writing programmer pages

- Pages in `docs/programmer/code/` say what can't be read quickly from the code: what exists, what it is called, where it is, why. Don't repeat the code.
- A code decision that is hard to reverse, surprising without context and the result of a real trade-off gets an ADR in `docs/programmer/adr/` (`0001-slug.md`, in the `/domain-modeling` format). An overturned ADR stays, marked `superseded by ADR-NNNN`.
