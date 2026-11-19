---
summary: The things lying on the morning desk as built, the worker's documents, the notebook of basic rules and the scroll of what was said, and how they are dragged, stored and kept in the state.
keywords: [documents, notebook, scroll, desk_document.gd, desk_notebook.gd, desk_scroll.gd, state.desk, move_document, KEEP_ON_DESK, state.dialogue, 서류, 수첩, 두루마리]
---
# Papers on the desk

Part of the [[intake-screen]]. The tools that act on them are in [[desk-tools]].

## Documents
`scenes/desk_document.gd`, nodes `ApplicationDoc`, `IdCardDoc`, `PermitDoc`.

- Dragged with the mouse. Where they rest is `state.desk` (centres in desk pixels, bottom first), changed by the `move_document` action.
- They may hang off the desk's edge, cut off there (`DeskDocs` clips), as long as `Sim.KEEP_ON_DESK` pixels across and down stay on it.
- The application (`GameData.STAMPED_DOCUMENT`) is the one every worker has and always hands in. It has a fixed size (`Sim.APPLICATION_SIZE`) with a stamp box near its bottom (`StampBox`, `Sim.STAMP_BOX`). `Findings` on it lists the denial reasons found so far.

## Notebook
`scenes/desk_notebook.gd`, node `Notebook`, buttons `NotebookClose`, `NotebookPrev`, `NotebookNext`. It holds the basic rules.

- Kept small in `NotebookTray` at the desk's edge.
- Dragged out (`move_document`) it is in `state.desk` as `Sim.NOTEBOOK`, and it stays when workers come and go.
- `state.notebook` holds its place (tray or desk), whether it is open, and its page. Actions: `open_notebook`, `turn_notebook_page`, `close_notebook`, `store_notebook`.
- What its pages show comes from `data/notebook.csv` and `data/notebook_rules.csv` ([[data-tables]]).

## Scroll
`scenes/desk_scroll.gd`, node `Scroll`, its head `ScrollHead`, lines `ScrollLine0`, ... (두루마리).

- It holds everything said at the counter with the called worker, the player's questions too (`state.dialogue`, as locale keys).
- Only its head shows at the desk's bottom edge beside the quill.
- Dragged out (`move_document`, `Sim.SCROLL`, x and y the middle of its head) it shows all its lines and may run off the desk, pulled up to read as far as `KEEP_ON_DESK` allows.
- Its head brought back to its place stores it (`store_scroll`). It goes back and starts empty when the worker goes.
- A new line out of sight wiggles the head.
