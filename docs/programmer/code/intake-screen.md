---
summary: The morning intake screen (오전 접수 심사) as built, its layout and areas, the booth, asking for documents, patience, the reply line, and closing the booth.
keywords: [morning, intake, gameplay.tscn, BoothArea, CallBell, AskButton, FeedbackLine, patience, CloseBoothButton, AREAS, 오전 접수 심사, 창구, 서류 요청, 인내심]
---
# Morning intake screen

`scenes/gameplay.tscn` and `scenes/gameplay.gd`. New Game opens day 1's 오전 접수 심사. The plan and the user's decisions: [01-오전-접수-심사-프로토타입](../plans/01-오전-접수-심사-프로토타입.md) (steps A1, B1, B2).

The papers on the desk are in [[desk-papers]], the stamps, quill and handing over in [[desk-tools]].

## Layout
Layout 안 B, with placeholder boxes. The rects are `AREAS` in `scenes/gameplay.gd`.

- **Booth** (`BoothArea`, left): the called worker `WorkerPortrait`, the bell `CallBell`, the ask button `AskButton`.
- **Icon row** (`StatusBar`): waiting workers on the left, slots on the right.
- **Desk** (`DeskArea`, right): the calendar `DateCalendar`, the approval counter `CounterIcons`, the notebook and the called worker's documents in `DeskDocs`.
- **Feedback** (`FeedbackBar` along the bottom, with `FeedbackLine`).

No numbers are on screen; reputation is hidden.

## Calling a worker
Ringing the bell plays a hand-over animation. `finish_animations()` on the gameplay scene jumps to the resting picture, and command-line screenshots call it.

## Asking for documents
Missing documents are not a sticker: `AskButton` in the booth (서류 요청, the `ask_documents` action) asks the worker.

- A worker who forgot a document (any one but the application; `held` on the worker, `balance.csv` `forgot_percent`) hands it over.
- Forgetting never changes the verdict: `answer` always counts every document they have. So a qualified worker approved without asking is a correct approval. A problem only on the forgotten paper needs asking before a denial can show it.
- A worker without the document says so (`reply.lacks`) and stays.
- Asking when nothing is missing, or asking one without it again, costs `ask_patience_seconds`.
- Missing documents are shown like any other denial, with the quill: the `reply.lacks` line in the scroll and the notebook's documents line (`GameData.SCROLL_SPOT`, `GameData.NOTEBOOK_LINE_SPOT`).

## Patience
Patience shows only as a stage (`Sim.patience_stage`): `PatienceMark` by the face and a line on `FeedbackLine`. Both are placeholders until there are faces.

## The reply and the worker going
- The answer to a hand-over (`state.reply`: `approved_ok`, `approved_wrong` with `state.reply_reasons`, `denied`, `left`) shows on `FeedbackLine` until the next call. The lines are placeholders, `reply.*` in `locale/ui.csv`.
- A worker going sinks out of the booth (`WorkerLeaving`). An angry one (`state.reply` `left`) shakes first.

## Closing the booth
When the work is over (`state.phase` `intake_over`), `CloseBoothButton` (the `close_booth` action; a placeholder for a lever) closes the booth and the afternoon begins: [[afternoon-screen]].
