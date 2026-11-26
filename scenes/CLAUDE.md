# scenes/

Screens. They read `Game.state` and call `Game.do_action()` or `App`; they hold no game state. Before changing a screen, read its page in `docs/code/`:

| File | Page |
|---|---|
| `main_menu.*`, `pause_menu.gd` | `docs/code/menus.md` |
| `gameplay.*` (morning: layout, booth, asking, patience, reply) | `docs/code/intake-screen.md` |
| `desk_document.gd`, `desk_notebook.gd`, `desk_scroll.gd` | `docs/code/desk-papers.md` |
| `desk_stamps.gd`, the quill and handing over in `gameplay.gd` | `docs/code/desk-tools.md` |
| `gameplay.gd` (afternoon: map, staff cards, dispatch) | `docs/code/afternoon-screen.md` |
| `desk_report.gd` | `docs/code/day-report.md` |

- Boxes, paper, lines of text, colours and fonts come from `ui/parts.gd`. Read `docs/code/ui-parts.md` before building a piece, and add a new shared piece there instead of copying one.
- Text is a locale key, never words: `docs/code/screen-text.md`.
- Tweens, reordering children, freeing nodes: `docs/code/godot-notes.md`.
- After changing what a screen has or does, update its page in the same turn.
