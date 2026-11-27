# Index of docs/programmer/

Written by `python tools/kb.py index`; never edit it by hand. The code: how the game is built, coding standards, decisions about code. One line per page: what it holds.
Find by word with `python tools/kb.py find programmer WORD ...`, then read only the section you need (`kb.py toc PAGE`).

## glossary

This compartment's part of the one glossary.

- [GLOSSARY](GLOSSARY.md): The programmer's part of the one glossary, the words for building the game (spec, ticket, action, tick, scenario, snapshot, bridge); read together with the designer's and the writer's parts.

## code

How the game is built: standards, screens, systems, data tables, dev tools.

- [afternoon-screen](code/afternoon-screen.md): The afternoon screen (오후 인력 배치) as built, its own screen module and the three signals it tells the day screen with, the queries it asks Sim, the village map, missions and their bars, the staff as a hand of cards, dragging staff onto missions, the work filling in at the end, and the scenarios its tests start from.
- [core-flow](code/core-flow.md): How the game runs as a whole, the three autoloads, the path of one action, the phases of a day and which action moves between them, the afternoon's queries in Sim, what resets each day, and the state fields no screen page covers.
- [data-tables](code/data-tables.md): Every tuning table in data/*.csv with its columns and what reads it (days, balance, documents, notebook, rules, reasons, origins, problems, names, missions), and the rules all tables follow.
- [day-report](code/day-report.md): The end-of-day report (하루 끝 알림) as built, one long sheet on the bare desk with the day's numbers, reputation in words, new staff and the day's construction, and the button that opens the next morning.
- [desk-papers](code/desk-papers.md): The things lying on the morning desk as built, the worker's documents, the notebook of basic rules and the scroll of what was said, and how they are dragged, stored and kept in the state.
- [desk-tools](code/desk-tools.md): The morning desk's tools as built, the approve and deny stamps, the quill for pointing out evidence (증거 짚기), and handing the stamped application to the officer or back to the worker.
- [dev-tools](code/dev-tools.md): Reference for driving the game from the command line, every gd.py command, the dev flags after --, the debug bridge commands, scenarios and replays (with the afternoon's scenarios), and screenshots and baselines.
- [godot-notes](code/godot-notes.md): Things learnt the hard way in this project, Godot behaviours that broke scenes or tests and the fix for each, plus the engine, rendering and font settings to keep.
- [intake-screen](code/intake-screen.md): The morning intake screen (오전 접수 심사) as built, its layout and areas, the booth, asking for documents, patience, the reply line, and closing the booth.
- [menus](code/menus.md): The main menu and the pause menu, their nodes and what each button does.
- [screen-text](code/screen-text.md): How text reaches the screen, the locale/*.csv files and their keys, ids in the state instead of words, names and typos, and what the locale and state-id tests refuse.
- [standards](code/standards.md): The coding standards, read before touching any code. The nine architecture rules that keep snapshots and replays working, the working loop and its commands, what the folders hold, and the code conventions.
- [ui-parts](code/ui-parts.md): The pieces screens are built from and where each lives, the shared colours, fonts and builders in ui/parts.gd, the builders other scripts offer, and the helpers still private to gameplay.gd.

## plans

Build plans from before the issue tracker, each with the user's decisions.

- [01-오전-접수-심사-프로토타입](plans/01-오전-접수-심사-프로토타입.md): 오전 접수 심사 프로토타입의 구현 계획과 단계(A1, B1, B2 등), 그리고 사용자가 내린 결정들. 화면 배치, 서류, 도장, 증거 짚기, 넘기기, 인내심의 설계 근거.
- [02-다국어-지원](plans/02-다국어-지원.md): 다국어 지원 재설계의 계획과 결정. 상태에는 id만 두고 화면 글은 locale에서 찾는 구조가 된 이유.
- [03-데이터-편집-도구](plans/03-데이터-편집-도구.md): 데이터 편집 도구(Data Desk)의 계획. 11/9에 도구를 지웠고, 구조가 확정되면 데이터마다 전용 도구를 만들기로 했다.
- [04-오후-인력-배치](plans/04-오후-인력-배치.md): 오후 인력 배치의 설계와 사용자의 결정(11/6). 마을 지도, 임무, 일꾼 카드, 배치, 진행도.
- [05-설계-대비-점검](plans/05-설계-대비-점검.md): 11/9에 예전 desk들(설계, 설정)과 빌드를 비교한 점검. 어긋난 곳, MVP에 필요한 것, 막고 있는 열린 질문.

## adr

Decisions about code and programming, one per file, kept even when superseded.

- [0001-all-state-in-gamestate-as-data](adr/0001-all-state-in-gamestate-as-data.md): All game state lives in GameState as JSON-friendly data
- [0002-state-changes-only-through-actions](adr/0002-state-changes-only-through-actions.md): State changes only through actions
- [0003-deterministic-simulation](adr/0003-deterministic-simulation.md): The simulation is deterministic
- [0004-ids-in-state-text-from-locale](adr/0004-ids-in-state-text-from-locale.md): The state holds ids; text on screen comes from locale files by key
- [0005-tuning-numbers-in-csv](adr/0005-tuning-numbers-in-csv.md): Tuning numbers live in data/*.csv, not in code
- [0006-dev-code-is-debug-only](adr/0006-dev-code-is-debug-only.md): dev/ is loaded in debug builds only and uses no class_name
- [0007-no-general-data-editing-tool](adr/0007-no-general-data-editing-tool.md): No general data editing tool
