# Index of docs/

Written by `python tools/kb.py index`; never edit it by hand. One line per page: what it holds.
Find by word with `python tools/kb.py find WORD ...`, then read only the section you need (`kb.py toc PAGE`).

## code

How the game is built: screens, systems, data tables, dev tools.

- [afternoon-screen](code/afternoon-screen.md): The afternoon screen (오후 인력 배치) as built, the village map, missions and their bars, the staff as a hand of cards, dragging staff onto missions, and the work filling in at the end.
- [data-tables](code/data-tables.md): Every tuning table in data/*.csv with its columns and what reads it (days, balance, documents, notebook, rules, reasons, origins, problems, names, missions), and the rules all tables follow.
- [day-report](code/day-report.md): The end-of-day report (하루 끝 알림) as built, one long sheet on the bare desk with the day's numbers, reputation in words, new staff and the day's construction, and the button that opens the next morning.
- [desk-papers](code/desk-papers.md): The things lying on the morning desk as built, the worker's documents, the notebook of basic rules and the scroll of what was said, and how they are dragged, stored and kept in the state.
- [desk-tools](code/desk-tools.md): The morning desk's tools as built, the approve and deny stamps, the quill for pointing out evidence (증거 짚기), and handing the stamped application to the officer or back to the worker.
- [dev-tools](code/dev-tools.md): Reference for driving the game from the command line, every gd.py command, the dev flags after --, the debug bridge commands, scenarios and replays, and screenshots.
- [godot-notes](code/godot-notes.md): Things learnt the hard way in this project, Godot behaviours that broke scenes or tests and the fix for each, plus the engine, rendering and font settings to keep.
- [intake-screen](code/intake-screen.md): The morning intake screen (오전 접수 심사) as built, its layout and areas, the booth, asking for documents, patience, the reply line, and closing the booth.
- [menus](code/menus.md): The main menu and the pause menu, their nodes and what each button does.
- [screen-text](code/screen-text.md): How text reaches the screen, the locale/*.csv files and their keys, ids in the state instead of words, names and typos, and what the locale and state-id tests refuse.

## plans

Build plans, each with the user's decisions.

- [01-오전-접수-심사-프로토타입](plans/01-오전-접수-심사-프로토타입.md): 오전 접수 심사 프로토타입의 구현 계획과 단계(A1, B1, B2 등), 그리고 사용자가 내린 결정들. 화면 배치, 서류, 도장, 증거 짚기, 넘기기, 인내심의 설계 근거.
- [02-다국어-지원](plans/02-다국어-지원.md): 다국어 지원 재설계의 계획과 결정. 상태에는 id만 두고 화면 글은 locale에서 찾는 구조가 된 이유.
- [03-데이터-편집-도구](plans/03-데이터-편집-도구.md): 데이터 편집 도구(Data Desk)의 계획. 11/9에 도구를 지웠고, 구조가 확정되면 데이터마다 전용 도구를 만들기로 했다.
- [04-오후-인력-배치](plans/04-오후-인력-배치.md): 오후 인력 배치의 설계와 사용자의 결정(11/6). 마을 지도, 임무, 일꾼 카드, 배치, 진행도.
- [05-설계-대비-점검](plans/05-설계-대비-점검.md): 11/9에 예전 desk들(설계, 설정)과 빌드를 비교한 점검. 어긋난 곳, MVP에 필요한 것, 막고 있는 열린 질문.

## art

Art style, image prompts, the list of generated assets.

- [prompts](art/prompts.md): 이미지 에셋의 공통 화풍, 에셋별 생성 프롬프트(픽셀 크기, 투명), Steam 공개용 AI 생성 에셋 목록.

## gdd

- [노에라-인력-사무소-빌드-기준-GDD](gdd/노에라-인력-사무소-빌드-기준-GDD.md): 11/1 빌드만 보고 적은 GDD. 그 뒤에 만든 것(오후, 하루 끝 보고 등)은 없으므로 지금 상태는 docs/code/를 본다.

## (top)

- [open](open.md): Everything not decided yet, by area (story, lore, design, build), so that nothing undecided is written into a page as fact; each item says what is known and what is open.
