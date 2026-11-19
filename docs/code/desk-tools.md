---
summary: The morning desk's tools as built, the approve and deny stamps, the quill for pointing out evidence (증거 짚기), and handing the stamped application to the officer or back to the worker.
keywords: [stamp, quill, evidence, point_out, findings, hand_over, officer, desk_stamps.gd, StampTray, HeldStamp, HeldQuill, OfficerArm, BoothHint, 도장, 깃펜, 증거 짚기, 반려, 승인]
---
# Tools on the desk

Part of the [[intake-screen]]. The papers they act on are in [[desk-papers]].

`scenes/desk_stamps.gd`, node `StampTray`: `StampApprove`, `StampDeny` and `QuillButton` lie on the desk beside `NotebookTray`, drawn over the papers. Clicking one lifts it out of its place (each has a `Body`) onto the cursor, and it always returns to that place.

## Stamps
- A stamp in hand (`HeldStamp`) shows the mark it will leave under the cursor.
- A click on the application stamps it there: the `stamp` action with `x`, `y` from the application's centre.
- A stamp counts only if at least `balance.csv`'s `stamp_min_overlap_percent` of its mark lies in the stamp box (`Sim.stamp_hits_box`). A click on the application short of that only shakes the held stamp, which stays in hand.
- Every mark stays in `state.stamps`. The last stamp is the verdict (`state.stamp`).
- On screen (`StampMark0`, ...) only the latest keeps its colour. Older marks turn grey and fade a step with each later stamp (`DeskDocument.OLD_STAMP_ALPHA`, three steps), then are no longer drawn.

## Quill: pointing out evidence
A denial needs evidence (증거 짚기).

1. `QuillButton` picks up the quill (`HeldQuill`, its nib at the cursor).
2. Click two spots. A spot is a field's line on a paper, a line in the scroll, the calendar `DateCalendar`, or the notebook open at its permit origins page or at a rule line.
3. The pair is the `point_out` action.

- A rule's two spots are `GameData.evidence(rule)`:
  - `same`: its two fields.
  - `not_expired`: the date and `GameData.CALENDAR_SPOT`.
  - `permit_origin`: the origin and `GameData.NOTEBOOK_SPOT`.
  - `all_present`: the worker's line saying so and the rule's notebook line (so that rule must have one).
- A pair showing a rule the worker really broke goes into `state.findings`: a red line flashes, and `Findings` on the application lists the reasons.
- Any other pair changes nothing: the second spot is framed too (`QuillMark1`, `QuillMark2`), the quill shakes (`QuillShake`) and both frames go.
- After any pair the quill goes back to the tray.
- A click on no spot (a paper's margin, the desk) only shakes the quill (its "shakes" meta counts), which stays in hand with its first spot.
- A denial is right only with a finding. Its reason is the first finding's.

## Handing over
The `hand_over` action, `to`: `officer` or `worker`.

- **Approved:** holding an application stamped approve at the desk's right (`Gameplay.OFFICER_SLOT`) brings the officer's arm in diagonally from the bottom right corner (`OfficerArm`, `OfficerHand`, placeholder boxes). Near the hand (`OFFICER_HAND_AT`) the paper snaps on (`OFFICER_SNAP`), and let go there it is taken.
- **Denied:** a denied application held frames `BoothArea` (`BoothHint`). Over the booth the paper is shown small (`BoothPaper`, `HELD_SCALE`; the real one stays clipped on the desk), and let go with the cursor there it goes back to the worker.
- Any other application let go over the booth shakes and stays.
- The other papers go back with the worker.
- The answer shows on `FeedbackLine` ([[intake-screen#The reply and the worker going]]).
