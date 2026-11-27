---
summary: The end-of-day report (하루 끝 알림) as built, one long sheet on the bare desk with the day's numbers, reputation in words, new staff and the day's construction, and the button that opens the next morning.
keywords: [report, day report, desk_report.gd, DayReport, ReportClip, NextDayButton, next_day, Sim.day_report, work_done, 하루 끝 알림, 하루 끝 보고, 오늘의 공사]
---
# End-of-day report

Shown when `state.phase` is `report`, after the [[afternoon-screen]].

- `ReportClip`, the bare desk, covers the whole screen.
- The 하루 끝 알림 (`scenes/desk_report.gd`, node `DayReport`) lies on it as one long sheet, pulled up and down by hand or the wheel.
- Its content is `Sim.day_report`: the day's work in numbers, the slots, the reputation in words, the new staff, and "오늘의 공사" (`work`: one line per mission worked on, from `state.work_done`; locale keys `report.work`, `report.work_none`, `report.work_line`, `report.work_built`). The construction section is temporary.
- `NextDayButton` at its end (the `next_day` action; later a signature) opens the next morning.
