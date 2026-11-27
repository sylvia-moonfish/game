# Index of docs/

Written by `python tools/kb.py index`; never edit it by hand. One line per page: what it holds.
Find by word with `python tools/kb.py find WORD ...`, then read only the section you need (`kb.py toc PAGE`).

## code

How the game is built: screens, systems, data tables, dev tools.

- [afternoon-screen](code/afternoon-screen.md): The afternoon screen (오후 인력 배치) as built, the village map, missions and their bars, the staff as a hand of cards, dragging staff onto missions, and the work filling in at the end.
- [core-flow](code/core-flow.md): How the game runs as a whole, the three autoloads, the path of one action, the phases of a day and which action moves between them, what resets each day, and the state fields no screen page covers.
- [data-tables](code/data-tables.md): Every tuning table in data/*.csv with its columns and what reads it (days, balance, documents, notebook, rules, reasons, origins, problems, names, missions), and the rules all tables follow.
- [day-report](code/day-report.md): The end-of-day report (하루 끝 알림) as built, one long sheet on the bare desk with the day's numbers, reputation in words, new staff and the day's construction, and the button that opens the next morning.
- [desk-papers](code/desk-papers.md): The things lying on the morning desk as built, the worker's documents, the notebook of basic rules and the scroll of what was said, and how they are dragged, stored and kept in the state.
- [desk-tools](code/desk-tools.md): The morning desk's tools as built, the approve and deny stamps, the quill for pointing out evidence (증거 짚기), and handing the stamped application to the officer or back to the worker.
- [dev-tools](code/dev-tools.md): Reference for driving the game from the command line, every gd.py command, the dev flags after --, the debug bridge commands, scenarios and replays, and screenshots.
- [godot-notes](code/godot-notes.md): Things learnt the hard way in this project, Godot behaviours that broke scenes or tests and the fix for each, plus the engine, rendering and font settings to keep.
- [intake-screen](code/intake-screen.md): The morning intake screen (오전 접수 심사) as built, its layout and areas, the booth, asking for documents, patience, the reply line, and closing the booth.
- [menus](code/menus.md): The main menu and the pause menu, their nodes and what each button does.
- [screen-text](code/screen-text.md): How text reaches the screen, the locale/*.csv files and their keys, ids in the state instead of words, names and typos, and what the locale and state-id tests refuse.
- [ui-parts](code/ui-parts.md): The pieces screens are built from and where each lives, the shared colours, fonts and builders in ui/parts.gd, the builders other scripts offer, and the helpers still private to gameplay.gd.

## design

Game design that is decided: rules, systems, structure.

26 pages, listed in [design/INDEX.md](design/INDEX.md): 개요 1, 시스템 18, 참고 3, 콘텐츠 3, 표현 1.

## story

This game's story: premise, factions, characters, storylines, endings.

### 게임

- [노에라 인력 사무소 (게임)](story/노에라%20인력%20사무소%20(게임).md): 게임 「노에라 인력 사무소」의 제목과 영문 제목, 이야기의 전제, 이야기의 출발점과 시작 시점, 배경 문서(노에라 개척, 노에라 인력 사무소) 안내, 엠브릴을 둘러싼 세 세력, 시작 시점의 개척지 지배, 등장인물(사무소장, 네페티아, 오르테시아 기사단장 카엘리우스, 개척단의 리더 나즈하, 자히룬 연구자들, 아르드바시 방랑자들) 안내, 줄거리(세 진영의 의뢰와 이야기의 갈림, 오르테시아 기사단 쪽, 아르드바시·바즈라크 쪽), 결말(혼돈의 통로가 열리는 결말, 바즈라크 제국군이 점령하는 결말, 트루 엔딩)

### 역사

- [노에라 개척](story/노에라%20개척.md): 필로니아의 노에라 개척 사업, 공백지였던 개척 이전의 노에라, 자히룬 방랑자들의 도착과 연구, 필로니아와 바즈라크 제국의 대치, 개척에 이르기까지의 뒷배경(공회정의 무관심, 제국의 움직임, 검술 공회·공업 공회·마법 공회·야금과 채광 공회의 관심, 공회정의 결정, 개척단 파견과 그 목적), 개척단 파견의 공식 목적과 공회정의 속사정, 엠브릴 발견부터 인력 사무소 개소까지의 경과(727–728년), 급히 꾸려진 개척단, 이전 개척과의 차이, 엠브릴을 둘러싼 세 세력(자히룬, 바즈라크 제국, 필로니아 공화국), 오르테시아 기사단의 임시 지배와 관할을 둘러싼 정치적 알력

### 인물

- [나즈하](story/나즈하.md): 노에라 개척단을 이끄는 자히룬 나즈하, 이름, 종족과 성별, 겉으로 보이는 나이, 출신과 소속(쇠의 도시, 채광 공회의 감독관), 아르드바시 떠돌이를 따라 쇠의 도시로 와 광부가 된 내력, 광부와 감독관으로 일하며 감정을 되찾는다는 목표가 옅어지고 새 목표가 생겨난 일, 개척단을 맡게 된 경위(공회정의 임명과 채광 공회 공회장의 추천), 노에라 개척지의 임시 촌장, 성격(공정성, 합리적인 절차, 공리적인 효율을 우선함, 거시적인 도덕과 철학에 대한 무관심), 인물상(손이 닿는 범위 안의 공리주의와 그 경계 밖을 내치는 냉철함), 이야기에서의 역할, 성격의 참고 캐릭터
- [네페티아](story/네페티아.md): 노에라 인력 사무소를 운영하는 셰네티 네페티아, 셰네티로서의 정체성, 오래된 셰네티로서 필로니아에서 활동해 온 내력, 관찰하고 기록하려는 동기(인간들이 단체를 이루어 협력하고 적대하는 모습), 여러 지역의 사업과 공회정 안의 연줄, 아르벤티아의 사업체, 대륙에 퍼진 단말 개체와 정세 파악, 노에라에 이르기까지(공회정에 인력 사무소를 제안, 아르벤티아의 단말 개체와 사무소장을 데려감), 개척 이전에 파악하고 짐작한 것, 사무소 기록원의 역할, 사무소장과의 관계, 이름의 어원
- [사무소장](story/사무소장.md): 노에라 인력 사무소의 사무소장, 이야기의 주인공이자 플레이어가 맡는 인물, 메나르라는 점, 아르벤티아의 네페티아 사업체에서 일하다 노에라로 오게 된 경위, 시작할 때 아는 것(개척단의 표면적 목적뿐), 사무소에서의 역할, 네페티아와의 공동 경영, 일을 맡기는 세 진영(자히룬, 오르테시아 기사단장, 아르드바시 방랑자), 네페티아와의 관계
- [카엘리우스](story/카엘리우스.md): 오르테시아 기사단의 젊은 기사단장 카엘리우스, 종족과 성별, 외모, 겉으로 보이는 인상과 인망, 계산적인 속내, 노에라에서 꾀하는 것(기사단의 임시 관할을 정식 관할로 만들려는 밑작업), 좌천된 내력, 사무소에 맡기는 일, 성격의 참고 캐릭터

### 조직

- [노에라 인력 사무소](story/노에라%20인력%20사무소.md): 노에라 인력 사무소의 정의와 개소, 네페티아가 공회정에 제안해 개척단과 함께 파견된 경위, 업무(구직 심사, 인력 배정), 운영 구조(네페티아의 기록원, 사무소장), 설립 배경, 영향력

## lore

The world: peoples, nations, places, organisations, principles, naming.

78 pages, listed in [lore/INDEX.md](lore/INDEX.md): 국가 4, 문화 5, 생물 4, 세계 원리 4, 용어 3, 작명 10, 조직 4, 종족 10, 지리 6, 지역 28.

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

## open

Everything not decided yet, one page per area.

- [미정 - 설계 - 단체와 성장](open/미정%20-%20설계%20-%20단체와%20성장.md): 단체와 관계도, 마을과 사무소의 성장, 여관, 점심 스토리 이벤트의 열린 설계 질문
- [미정 - 설계 - 오전 심사](open/미정%20-%20설계%20-%20오전%20심사.md): 오전 접수 심사, 서류, 기본 규칙의 변화, 화면과 조작, 접근성, 첫 플레이 경험의 열린 설계 질문
- [미정 - 설계 - 오후와 임무](open/미정%20-%20설계%20-%20오후와%20임무.md): 오후 인력 배치와 진행도, 임무의 브랜치와 flag, 사이드 임무의 열린 설계 질문
- [미정 - 설계 - 전체](open/미정%20-%20설계%20-%20전체.md): 게임 개요, 범위, 용어, 핵심 루프, 실패와 저장, 엔딩 구조, 빌드에서 미룬 것의 열린 설계 질문
- [미정 - 설정](open/미정%20-%20설정.md): 세계 설정에서 아직 정하지 않은 것: 종족, 나라, 지역, 조직, 역사의 빈 곳
- [미정 - 이름](open/미정%20-%20이름.md): 아직 이름이 없는 것: 마을, 개척단, 인물, 지명 등 지어야 할 이름
- [미정 - 이야기](open/미정%20-%20이야기.md): 이 게임의 이야기에서 아직 정하지 않은 것: 인물, 줄거리, 분기, 결말, 날짜

## adr

Decisions about code and programming, one per file, kept even when superseded.

- [0001-all-state-in-gamestate-as-data](adr/0001-all-state-in-gamestate-as-data.md): All game state lives in GameState as JSON-friendly data
- [0002-state-changes-only-through-actions](adr/0002-state-changes-only-through-actions.md): State changes only through actions
- [0003-deterministic-simulation](adr/0003-deterministic-simulation.md): The simulation is deterministic
- [0004-ids-in-state-text-from-locale](adr/0004-ids-in-state-text-from-locale.md): The state holds ids; text on screen comes from locale files by key
- [0005-tuning-numbers-in-csv](adr/0005-tuning-numbers-in-csv.md): Tuning numbers live in data/*.csv, not in code
- [0006-dev-code-is-debug-only](adr/0006-dev-code-is-debug-only.md): dev/ is loaded in debug builds only and uses no class_name
- [0007-no-general-data-editing-tool](adr/0007-no-general-data-editing-tool.md): No general data editing tool

## agents

What the engineering skills read: the issue tracker, the triage labels, the domain docs.

- [domain](agents/domain.md): Domain Docs
- [issue-tracker](agents/issue-tracker.md): Issue tracker: GitHub
- [triage-labels](agents/triage-labels.md): Triage Labels
