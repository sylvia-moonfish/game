# core/

Programmer compartment. Read `docs/programmer/code/standards.md` before changing code.

The simulation. No nodes. `class_name` on every script.

| Script | Holds |
|---|---|
| `game_state.gd` | `GameState`: all state as data. `FORMAT` is bumped when its shape changes. |
| `sim.gd` | `Sim`: the rules. |
| `actions.gd` | `Actions`: named player actions, `act_<name>`. |
| `snapshot.gd` | `Snapshot`: the file format (documented at its top), migration in `base_state()`, `missing_ids()`. |
| `game_data.gd` | `GameData`: reads `data/*.csv`. Tables: `docs/programmer/code/data-tables.md`. |
| `locale.gd` | `Locale`: reads `locale/*.csv`. `docs/programmer/code/screen-text.md`. |
| `inspection.gd` | `Inspection`: applies the basic rules to a worker's documents. |
| `worker_gen.gd` | `WorkerGen`: makes the day's queue of workers. |

- How an action runs and how a day moves from phase to phase: `docs/programmer/code/core-flow.md`.
- A new field on `GameState`: bump `FORMAT`, migrate in `Snapshot.base_state()`, and check ids in `Snapshot.missing_ids()` if it points at data rows.
- A new number: a key in `data/balance.csv` and in `GameData.BALANCE_KEYS`, not a constant.
- A new rule gets a unit test in `tests/`.
