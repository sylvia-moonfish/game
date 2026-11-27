---
summary: How the game runs as a whole, the three autoloads, the path of one action, the phases of a day and which action moves between them, the afternoon's queries in Sim, what resets each day, and the state fields no screen page covers.
keywords: [afternoon_result, mission_at, takes_workers, is_sent, query, Game, App, Boot, autoload, do_action, state_changed, Actions, Sim, GameState, phase, intake, intake_over, afternoon, report, start_day, call_next, next_day, check_intake_end, verdicts, queue, outcome, events, 하루의 흐름, 단계]
---
# Core flow

The rules these follow are in [[standards]] (`Architecture rules`). The scripts in `core/` are listed in `core/CLAUDE.md`.

## Autoloads
| Node | Script | Does |
|---|---|---|
| `Boot` | `autoload/boot.gd` | Startup: sets the language, then hands over to `dev/dev_tools.gd` in a debug build, or starts a new game. |
| `Game` | `autoload/game.gd` | Holds `Game.state` and is the only thing that changes it. Runs the clock (`paused`), keeps the replay (`base_snapshot`, `action_log`). |
| `App` | `autoload/app.gd` | Which scene shows: `App.goto("menu" / "gameplay")`, `start_new_game()`, `quit_game()`. No game state. |

## One action
1. Anything (a button, a test, a scenario, the bridge) calls `Game.do_action(type, args)`.
2. `Actions.run()` finds `act_<type>` in `core/actions.gd`, which reads the args and calls one function in `Sim`.
3. The `Sim` function checks first and returns `Sim.fail(msg)` with nothing changed, or changes the state and returns `Sim.ok({...})`.
4. `Game` logs a successful action for the replay, then emits `action_done` and `state_changed`. Screens redraw from `Game.state` on `state_changed`.

Time is the `wait` action (`Sim.advance`): `Game` sends it every 0.1 s while the clock runs.

A new player verb: `act_<name>` in `Actions`, its rule in `Sim`, a unit test, and a line in the screen's page.

## A day
`state.phase` says which part of the day it is. The screen for all four is `scenes/gameplay.gd`.

| Phase | Shows | Leaves by |
|---|---|---|
| `intake` | The morning: [[intake-screen]] | `Sim.check_intake_end`, by itself, when the slots are full, the counter is used up or nobody waits (`state.end_reasons`). |
| `intake_over` | The booth, with `CloseBoothButton` | `close_booth` |
| `afternoon` | [[afternoon-screen]] | `end_afternoon` |
| `report` | [[day-report]] | `next_day` (also allowed from `intake_over`) |

The phases are plain strings compared in `Sim` and in `gameplay.gd`; a new phase needs each of those places looked at.

### The morning, one worker
1. `call_next` (the bell, `CallBell`): the front of `state.queue` comes to the counter (`state.called`), `patience_left` starts running down, their documents land in a pile.
2. The player asks, stamps, points out evidence: [[desk-papers]], [[desk-tools]].
3. `hand_over` grades it (`Sim.grade`) and notes it in `state.verdicts`; or patience runs out (`Sim.worker_leaves`). Either way `Sim._next_worker` takes their documents off the desk (the notebook stays), clears the judgement and runs `check_intake_end`.

Outcomes in `verdicts`: `correct_approval` (the worker joins `state.hired`), `wrong_approval`, `correct_denial`, `wrong_denial`, `left`. An approval, right or wrong, uses one of the counter. A wrong denial or a worker leaving lowers reputation.

### The afternoon's queries
`Sim` answers the questions of sending staff, for the actions and the afternoon screen alike, so a rule is changed in one place:

- `mission_at(state, lot)`: the mission on a place of the map.
- `takes_workers(state, mission)`: there and not built; `assign` refuses by it.
- `is_sent(state, worker)`: `unassign` refuses by it.
- `afternoon_result(state)`: what ending the afternoon now would add, one line per mission with a crew. `end_afternoon` computes it once, adds it and notes `{"mission", "added"}` in `state.work_done`; `day_report` builds its `work` lines from `work_done` with the same builder, the one place that says what "built today" is. So the bars, the progress added and the report cannot differ.

### What a new day resets
`Sim.start_day` rolls the visitors, builds the queue (`WorkerGen.make_queue`) and clears `hired`, `dispatch`, `work_done`, `verdicts`, `end_reasons`, `unseen`, the reply, the judgement and the worker's documents on the desk. Kept from day to day: `reputation`, `missions` (with their progress), `notebook`, `day`.

## State fields no screen page names
Every field has a comment in `core/game_state.gd`. These are the ones only the rules use:

- `queue`: today's workers still to come; each worker's shape is at the top of `core/worker_gen.gd`.
- `verdicts`, `end_reasons`, `unseen`, `reputation_at_start`: the day's record, read by `Sim.day_report`.
- `status`: only `playing`; the game has no ending yet.
- `events`: recent lines for debugging (`add_event`), not shown to the player.
- `total_ticks`, `next_id`, `rng_seed`, `rng_state`: the clock, the next worker id and the random generator.

Adding or changing a field: `core/CLAUDE.md`.
