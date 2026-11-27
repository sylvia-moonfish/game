---
summary: The afternoon screen (오후 인력 배치) as built, its own screen module and the three signals it tells the day screen with, the queries it asks Sim, the village map, missions and their bars, the staff as a hand of cards, dragging staff onto missions, the work filling in at the end, and the scenarios its tests start from.
keywords: [afternoon, dispatch, Sim.mission_at, Sim.takes_workers, Sim.is_sent, Sim.afternoon_result, scenario, day1_afternoon_three_staff, day6_afternoon_one_built, day1_afternoon_twelve_staff, AfternoonScreen, afternoon_screen.gd, assign_requested, unassign_requested, end_requested, MapLots, MAP_LOTS, StaffCards, STAFF_TRAY, assign, unassign, state.dispatch, state.missions, EndAfternoonButton, _play_work, work_done, 오후 인력 배치, 임무, 마을 지도, 일꾼 카드, 진행도]
---
# Afternoon screen

In `scenes/afternoon_screen.gd`; begins when the booth closes (`state.phase` `afternoon`). The plan and the user's decisions: [04-오후-인력-배치](../plans/04-오후-인력-배치.md).

`AfternoonScreen` covers the whole screen.

## The module and the day screen
The module draws the state it is given and never runs an action, like the day's report and the stamp tray. `scenes/gameplay.gd` only makes it (setting its size before adding it), calls it and runs the actions.

| The day screen calls | When |
|---|---|
| `refresh(state)` | Every `state_changed`. Shows or hides the screen by `state.phase`. |
| `relabel()` | The language changed: the cards are built again at the next `refresh`. |
| `finish_animations()` | From its own `finish_animations()`: ends the filling of the bars at once. |

| Signal | Means | The day screen runs |
|---|---|---|
| `assign_requested(worker, mission)` | A card or mark was let go on a mission that isn't built. | `assign` |
| `unassign_requested(worker)` | A sent worker's mark was let go on the strip. | `unassign` |
| `end_requested` | The afternoon was ended and the bars are full (at once with nobody sent). | `end_afternoon` |

- The signals carry a worker's id and a mission's id only. Lot numbers and the worker and mission dictionaries stay inside.
- `assign_requested` and `unassign_requested` are emitted deferred: the card is still handling its input, and the action's refresh frees it. `end_requested` is emitted at once.
- The module keeps the state it last drew (`_state`) for its cards and button to read.

## What it asks Sim
The module works out none of the rules of sending; it asks `Sim`, as the actions do.

| Query | Used for |
|---|---|
| `Sim.mission_at` | What each place shows; the place under the cursor. |
| `Sim.takes_workers` | Framing the place a carried card would go to. |
| `Sim.is_sent` | Who waits in the hand; whether a mark let go on the strip is taken off. |
| `Sim.afternoon_result` | The paler part of the bars, and filling them at the end. |

What each answers, and how the actions and the report use the same ones: [[core-flow#The afternoon's queries]].

## Village map
- Places for buildings: `MapLots`, `MapLot0`, ... at `MAP_LOTS`, `GameData.LOT_COUNT` of them, placeholder boxes.
- Each is an empty lot or shows the mission there: its `Name`, `State` and progress `Bar`, by `Sim.mission_stage` (`open`, `building`, `done`; the lot's "stage" meta).
- Missions are `state.missions`, copied from `data/missions.csv` at a new game, with progress kept from day to day.

## Today's staff: a hand of cards
Today's staff (`state.hired`) are held like a hand of cards along the bottom left: `StaffCards` in `STAFF_TRAY`, `StaffCard0`, ... with `Name`, `Species`, `Origin`; `StaffNone` when there are none.

- Upright, overlapping, only their names showing above the screen's bottom edge, the tops in an arc (`_hand_spot`). No tilting, which would break the pixels.
- The cursor over one pulls it up in front, a little larger (`STAFF_CARD`), all of it showing (its "pulled" meta). A pulled card moves to the last child, so find cards by name, not by order.
- Sizes: `HAND_CARD` in the hand, `STAFF_CARD` pulled; `HAND_PEEK`, `HAND_ARC`, `HAND_OVERLAP`.

## Sending staff
- A card is dragged (carried as `StaffDragged`, the place it would go to framed) onto a mission that isn't built: the `assign` action, kept in `state.dispatch` (cleared each day).
- A worker sent shows as a mark with their first letter under that place (`Crew`, `CrewMark0`, ...). The cursor over the mark shows the same larger card above it (`StaffZoom`, `StaffCardLarge`).
- A mark is dragged to another mission, or back to the strip (`unassign`). Let go anywhere else, nothing changes.
- Each place's bar shows the progress its crew will add in a paler part (`Expect`, from `Sim.afternoon_result`: `balance.csv` `work_per_worker` each for now, no more than the work left).

## Ending the afternoon
`EndAfternoonButton`:

1. Fills the bars one after another in the order of `Sim.afternoon_result` (`_play_work`, `WORK_FILL_TIME`, `WORK_PAUSE`). `WorkCover` blocks the mouse meanwhile. A mission the result calls `built` turns built.
2. Then emits `end_requested`, and the day screen calls `end_afternoon`, which adds the same result (past the work needed is lost), notes it in `state.work_done` (cleared each day) and brings the report (`state.phase` `report`): [[day-report]].

With nobody sent the report comes at once. The gameplay scene's `finish_animations()` skips the filling.

## Scenarios and tests
- Three scenarios reproduce the afternoon: `day1_afternoon_three_staff`, `day6_afternoon_one_built` and `day1_afternoon_twelve_staff` (what each holds: [[dev-tools]], "Snapshots, scenarios, replays").
- In `tests/ui/test_afternoon_screen.gd`, a test that needs staff or progress starts from one of them (`start_scenario`). The rest reach an afternoon with no staff by actions: every worker's patience runs out, then `close_booth`. No test writes the state or emits `state_changed` itself.
- The tests pick missions by stage (`_mission_at`), not by position, so they follow the scenario.
- `tests/test_afternoon_scenarios.gd` holds each scenario to what its name promises.

## Not built yet
Crew marks show only a first letter; long English mission names clip; lot coordinates are in code; finishing a mission does not open another; workers have no skills or stats.
