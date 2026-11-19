---
summary: Every tuning table in data/*.csv with its columns and what reads it (days, balance, documents, notebook, rules, reasons, origins, problems, names, missions), and the rules all tables follow.
keywords: [data, csv, tuning, balance.csv, days.csv, rules.csv, documents.csv, notebook.csv, notebook_rules.csv, reasons.csv, origins.csv, problems.csv, missions.csv, GameData, BALANCE_KEYS, CHECKS, reputation, 조정 값, 기본 규칙, 데이터]
---
# Tuning data (`data/*.csv`)

Numbers the user tweaks by hand live in CSV files, not in code (decided by the user). The user edits them in Excel ("CSV UTF-8"), Google Sheets or a text editor. `GameData` reads and validates them; on an error it keeps the old values and reports the line. `python tools/gd.py check-data` runs the game's own checks.

## Rules for all tables
- Rules read the data only when a day starts and copy the values into `GameState`, so snapshots and replays don't change when the files do.
- Each new value goes in a CSV (with a `note` saying it is temporary) rather than a constant in code.
- Every row has an id that never changes; its words are in `locale/` ([[screen-text]]).
- The `.csv.import` files use `importer="keep"` so Godot doesn't treat the CSVs as translations; copy one for any new CSV.
- The general Data Desk editing tool was removed (11/9), because much of the data and its format are still temporary. Once a data structure is settled, a special tool may be made for each kind of data that needs editing.

## The tables
- **`days.csv`**: `day,slots,counter,visitors_min,visitors_max,unqualified_min,unqualified_max,early_unqualified,note`. A day without a row uses the closest earlier row. `Sim.roll_visitors` rolls the unqualified count, then the visitors, never leaving fewer qualified workers than slots; low reputation then takes qualified workers away. At least `early_unqualified` unqualified workers (as many as there are, if fewer) come before the qualified worker who would fill the last slot; the order is otherwise random (`WorkerGen.make_queue`).
- **`balance.csv`**: `key,value,note`. Every key must be listed in `GameData.BALANCE_KEYS`. It holds:
  - the in-world calendar: day 1 is 312년 4월 10일 (a placeholder; the lore's date differs);
  - the generator's ranges and percentages (valid and expired days, name typos, missing documents, two problems);
  - the `reputation_*` keys: start (the baseline), limits, the drop per wrong denial or leaving, the recovery after a day with neither, and how many points below the baseline cost one qualified worker the next day (`Sim.lost_visitors`);
  - `stamp_min_overlap_percent`, `forgot_percent`, `ask_patience_seconds`, `work_per_worker`.
- **`documents.csv`**: one row per document field (`document,field,type`). Types (`GameData.FIELD_TYPES`): `text`, `name`, `species`, `origin`, `date`. A name, species or origin field holds ids; a date is a game day number shown with `GameData.date_text()`.
- **`notebook.csv`**: the notebook's pages: `page,shows`, where `shows` is `rules` or `permit_origins` (`GameData.NOTEBOOK_SHOWS`).
- **`notebook_rules.csv`**: the notebook's lines about the basic rules: `id` (the words are `notebook_rule.<id>` in `locale/`). The notebook lists each line that some rule points at (`GameData.notebook_lines(rules)`), once, in this file's order. A line no rule points at is allowed and not shown.
- **`rules.csv`**: the basic rules (기본 규칙): `rule,check,field_a,field_b,requires,reason,notebook`.
  - `notebook` is the id of the rule's line in `notebook_rules.csv`. Several rules can share one (both expiry rules point at "every document must be in date"). An empty cell leaves the rule out of the notebook (common sense, like matching names).
  - Fields are `document.field`.
  - A rule is skipped when a document it reads (its fields, plus the space-separated `requires`) wasn't handed in; then only "서류 미비" applies.
  - Checks the code knows are in `GameData.CHECKS` (`same`, `not_expired`, `permit_origin`, `all_present`).
  - Each rule's `reason` is a denial reason id from `reasons.csv`; several rules may share one. "사유 없음" is not in the list: a denial handed over with no reason picked counts as 사유 없음.
- **`reasons.csv`**: `id`: the denial reasons, in list order.
- **`origins.csv`**: `id,permit` (yes/no). The origin names are placeholders.
- **`problems.csv`**: `rule,weight`: how often an unqualified worker breaks each rule.
- **`names.csv`** (`id,part`; part is given or family) and **`species.csv`** (`id`): placeholder pools for generated workers.
- **`missions.csv`**: the afternoon's missions (임무): `id,lot,work`. `lot` is the place on the village map (0 to `GameData.LOT_COUNT` - 1, one mission each), `work` the progress needed to finish it. The name is `mission.<id>` in `locale/`. Copied into the state when a new game starts.
