# Checkpoint (working title)

Single-player 2D game for Steam: document inspection in the style of *Papers, Please* plus management simulation. On-screen title: 노에라 인력 사무소. Godot 4.7 (standard build), typed GDScript, 640×360 pixel art.

## How we build

Work moves through the engineering skills (`mattpocock-skills`): `/grill-with-docs` to settle a piece, `/to-spec` to publish it as a spec, `/to-tickets` to cut it into tickets, `/implement` to build one ticket with `/tdd` and `/code-review`. A spec covers the next stretch of play, not the whole game. A ticket is one small vertical slice; after each, show it working (a screenshot) and stop for the user's go-ahead. Running `/implement` is the user's word to commit that ticket; nothing else is committed or pushed unless the user says so. Ask the user about anything undecided. Reply in Korean.

The world, the story and the design are decided in conversation, and `docs/` is where they are kept. What `docs/design/` says about something not built yet is background until a spec takes it up; where a page and the build or the user's latest word differ, the page is the one to fix.

## Memory: `docs/`

`docs/` is your memory of this project. What is only in the chat is lost, so anything decided goes into a page. Only this file is always loaded; everything else you find when you need it.

**Finding** (do this before answering or building anything that touches the world, the story, the design or an existing screen):
1. `python tools/kb.py find WORD ...`: the pages about those words, best first, with the matching lines. Or read `docs/INDEX.md`: one line per page (a big area is listed in its own file: `docs/lore/INDEX.md`, `docs/design/INDEX.md`).
2. `python tools/kb.py toc PAGE`: a page's sections with line ranges. Read only the section you need.
3. Follow a link only when the answer depends on it.

| Area | Holds | Written in |
|---|---|---|
| `docs/code/` | How each screen and system is built: nodes, actions, state fields, data tables, dev tools | English |
| `docs/design/` | Game design that is decided: rules, systems, structure | Korean |
| `docs/story/` | This game's story: premise, factions, characters, storylines, endings | Korean |
| `docs/lore/` | The world: peoples, nations, places, organisations, principles; the glossary of every name (`GLOSSARY.md`), the naming data behind each name (`이름 등록부`) and the naming guides (`작명 가이드 - ...`); `calendar.json` | Korean |
| `docs/plans/` | Build plans from before the issue tracker; a new plan is a spec on the tracker | Korean |
| `docs/adr/` | Decisions about code and programming, one per file (`0001-slug.md`), in the `/domain-modeling` format | English |
| `docs/agents/` | What the engineering skills read: the issue tracker, the triage labels, the domain docs | English |
| `docs/art/` | Art style, image prompts, the list of AI-generated assets (for Steam's disclosure) | Korean |
| `docs/open/` | Everything not decided yet, one page per area (`미정 - 설정`, `미정 - 이름`, `미정 - 이야기`, ...) | Korean |

`scenes/`, `core/` and `tests/` each have a short `CLAUDE.md` that is loaded when you work there and points at the right pages.

**Writing:**
1. **In the same turn.** When the user decides something, or you build or change something, write it into its page before the turn ends. No separate step, no asking first.
2. **Only what is decided.** The user's statements are decisions. Your own ideas and options are not, until the user picks one. Something tentative ("아마", "A나 B") or still open goes in `docs/open/`, never into a page as fact. When an open item is decided, delete it there and write the fact on its page.
3. **Never invent.** No new names, events, causes, numbers or dates. If a page needs something the user hasn't decided, ask, or note it in `docs/open/`.
4. **The user's latest word wins.** Replace the old text everywhere it stands; don't keep the old version or a history (git has it). If it is unclear whether a new statement replaces an old one, ask. The one exception is an ADR: an overturned ADR stays, marked `superseded by ADR-NNNN`.
5. **One fact, one place.** Write it on the page that owns it and link to it elsewhere (`[[page]]`, `[[page#section]]`).
6. **Don't repeat the code.** `docs/code/` says what can't be read quickly from the code: what exists, what it is called, where it is, why. Lore, story and design say what is true, not how it was discussed. A code decision that is hard to reverse, surprising without context and the result of a real trade-off gets an ADR in `docs/adr/`. ADRs are for code and programming only: writing, story, lore and game-design decisions never get one.
7. **Small pages, one subject each.** Split a page that passes about 250 lines. Short sentences, lists and tables: written for you to scan, not for publication.
8. **A hidden truth** (something true in the world that the people in it don't know) goes in a `> [!진상]` callout that says who knows it.
9. **Every page starts with** `summary:` (one line: what the page holds, not the facts themselves) and `keywords:` (other names and words someone would search). Lore and story pages also have `category:`. Keep them true when the page changes. Pages in `docs/adr/` and `docs/agents/` have no such lines; their title says what they hold.
10. **A new or changed name** also changes its entry in `docs/lore/GLOSSARY.md` and its line in `docs/lore/이름 등록부.md`; a new kind of name follows that culture's naming guide. A new or changed design term changes its entry in `docs/design/GLOSSARY.md`. The root `GLOSSARY-MAP.md` lists both glossaries; link to one by path, never `[[GLOSSARY]]`.
11. After adding, renaming or re-summarising a page: `python tools/kb.py index`, then `python tools/kb.py check`.

## Agent skills

### Issue tracker

Issues, specs and tickets are GitHub issues in `sylvia-moonfish/game`, through the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

The five default labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Multi-context: the root `GLOSSARY-MAP.md` points at `docs/design/GLOSSARY.md` (game design, the vocabulary for code) and `docs/lore/GLOSSARY.md` (the world and story). No root `GLOSSARY.md`. ADRs in `docs/adr/`, for code only. See `docs/agents/domain.md`.

## Layout

What listing the folders doesn't show:

- `dev/` (dev flags, the debug bridge, screenshots) is loaded in debug builds only.
- `data/` (tuning values) and `locale/` (text shown on screen) are CSV files the user edits by hand.
- `out/` (screenshots, dumps, logs, drafts) is git-ignored and ignored by Godot.

## Architecture rules (these keep snapshots and replays working)

1. **All state lives in `GameState`, as JSON-friendly data.** Every variable on it that doesn't start with `_` is saved. Nodes never hold game state that matters, including which part of the day shows (`state.phase`).
2. **State changes only through actions.** UI, tests, scenarios and the bridge all call `Game.do_action(type, args)`. A new player verb is `act_<name>` in `core/actions.gd`, with the rules in `core/sim.gd`. An action validates first and returns `Sim.fail(msg)` without changing anything if it's refused.
3. **Keep it deterministic.** Randomness only from `state.roll()`, `state.chance()` and `state.pick()`. Time moves only in ticks of 0.1 s (`wait` action, or `Game.tick()`). Never `randi()`, `randf()`, `Time` or `delta` inside rules.
4. **Visuals are a function of state.** A scene must look right built fresh from `Game.state` (refresh on `state_changed`). Animations are transient; the resting picture comes from state.
5. **Clickable nodes have stable, unique names** (`ApproveButton`, `PassportDoc`) so the bridge and tests can find them.
6. **When the state's shape changes**, bump `GameState.FORMAT` and migrate in `Snapshot.base_state()`. Saves use the same snapshot format.
7. **The state holds ids, never text shown on screen.** Names, origins, species and reasons are ids into `data/*.csv`.
8. **Text shown on screen comes from `locale/*.csv`, by key.** Never write Korean (or any language) into scenes or scripts; tests fail on it.
9. **Numbers the user tunes live in `data/*.csv`**, not in code.

Details of 7 and 8: `docs/code/screen-text.md`. Of 9: `docs/code/data-tables.md`.

## Working loop

```bash
python tools/gd.py test                   # unit and UI tests, headless (FILTER optional)
python tools/gd.py check-data             # checks on data/*.csv and locale/*.csv
python tools/gd.py shot new_game          # screenshot of a scenario -> out/screenshots/new_game.png; Read it
python tools/gd.py start new_game         # run in the background, clock paused, bridge on :7777
python tools/gd.py cmd click node=NewGameButton
python tools/gd.py act wait ticks=5
python tools/gd.py stop
python tools/kb.py check                  # the knowledge base: summaries, links, index
```

Every command, flag and bridge command: `docs/code/dev-tools.md`.

1. **Reproduce first.** Find or write a scenario for the moment you're changing, named after the situation (`day5_forged_seal.json`).
2. **Look at it.** `shot`, then Read the PNG. Change the code, shot again, compare.
3. **Test before finishing.** A unit test for any new rule; a UI test for any new screen or button.
4. **Write it down.** Update the pages in `docs/` that the change touches.

## Art

The user generates images with their own tool. Build with placeholder boxes first, then hand the user an image-generation prompt for each asset (exact pixel size, transparency, shared style): `docs/art/prompts.md`.

## Conventions

- Tabs in `.gd`, `.tscn` and `.json` files; four spaces in `.py`. Static types (`var x: int`, `:=`, typed returns).
- `class_name` for `core/` scripts; never in `dev/` (those are preloaded), so release builds don't reference missing classes.
- Commit the `*.uid` files Godot creates. Never commit `.godot/` or `out/`. `export_presets.cfg` stays untracked.
- Fonts, rendering settings and Godot pitfalls: `docs/code/godot-notes.md`.
- **Release export:** the export preset's resource exclude filter is `dev/*, tests/*, scenarios/*, tools/*, out/*, docs/*`.
