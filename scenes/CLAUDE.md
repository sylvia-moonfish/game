# scenes/

Programmer compartment. Read `docs/programmer/code/standards.md` before changing code.

Screens. They read `Game.state` and call `Game.do_action()` or `App`; they hold no game state. A piece with its own file (`desk_*.gd`, `afternoon_screen.gd`) is given the state and tells `gameplay.gd` what the player did with signals; `gameplay.gd` runs the actions (`tests/test_code_rules.gd` fails on a piece that reaches `Game`). Before changing a screen, read its page in `docs/programmer/code/`:

| File | Page |
|---|---|
| `main_menu.*`, `pause_menu.gd` | `docs/programmer/code/menus.md` |
| `gameplay.*` (morning: layout, booth, asking, patience, reply) | `docs/programmer/code/intake-screen.md` |
| `desk_document.gd`, `desk_notebook.gd`, `desk_scroll.gd` | `docs/programmer/code/desk-papers.md` |
| `desk_stamps.gd`, the quill and handing over in `gameplay.gd` | `docs/programmer/code/desk-tools.md` |
| `afternoon_screen.gd` (map, staff cards, dispatch) | `docs/programmer/code/afternoon-screen.md` |
| `desk_report.gd` | `docs/programmer/code/day-report.md` |

- Boxes, paper, lines of text, colours and fonts come from `ui/parts.gd`. Read `docs/programmer/code/ui-parts.md` before building a piece, and add a new shared piece there instead of copying one.
- Text is a locale key, never words: `docs/programmer/code/screen-text.md`.
- Tweens, reordering children, freeing nodes: `docs/programmer/code/godot-notes.md`.
- After changing what a screen has or does, update its page in the same turn.
