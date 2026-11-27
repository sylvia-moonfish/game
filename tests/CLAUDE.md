# tests/

Programmer compartment. Read `docs/programmer/code/standards.md` before changing code.

- `test_*.gd`: headless unit tests, no autoloads or scenes. Extend `_suite.gd`.
- `ui/test_*.gd`: UI tests inside the real game, clicking real buttons. Extend `ui/_ui_suite.gd`; use `click()`, `node()` and `expect_screen()`. They always run in Korean. Start at a scenario with `start_scenario(name)` instead of writing the state.
- Run: `python tools/gd.py test` (a FILTER is optional).
- Every scenario in `scenarios/` is loaded by `test_every_scenario_loads`.
- `test_locale.gd` and `test_state_ids.gd` guard the text and id rules: `docs/programmer/code/screen-text.md`.
- Waiting for animations, finding nodes that change order, gripping hand cards: `docs/programmer/code/godot-notes.md`, "Tests".
