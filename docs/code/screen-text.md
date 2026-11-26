---
summary: How text reaches the screen, the locale/*.csv files and their keys, ids in the state instead of words, names and typos, and what the locale and state-id tests refuse.
keywords: [locale, translation, language, ui.csv, content.csv, names.csv, Locale.text, GameData.TEXT_KEYS, name_text, typo, ids, test_locale, test_state_ids, _relabel, pseudo, 다국어, 번역, 텍스트]
---
# Screen text and ids

The design and the user's decisions: [02-다국어-지원](../plans/02-다국어-지원.md).

## The state holds ids, never words
- Names, origins, species and reasons are stored as ids into `data/*.csv`.
- A name is `{"given", "family"}` name-part ids, plus `"typo": {"part", "seed"}` when misspelt. `GameData.name_text()` makes the typo from the seed, by the writing of the language shown: a Hangul vowel, or a Latin vowel.
- Look up what to show with `GameData.field_text()`, `name_text()`, `origin_name()`, `species_name()`, `reason_name()`.
- Every data row has an id that never changes, so rows can be renamed or translated without breaking saves. A save pointing at a deleted row is refused (`Snapshot.missing_ids()`).
- `tests/test_state_ids.gd` fails if any Korean text reaches the state.

## Text comes from `locale/*.csv`, by key
- A scene node holds the key as its text (`menu.new_game`), and Godot shows the translation. Code calls `Locale.text("doc.valid_until", {"date": ...})`.
- Never write Korean (or any language) into scenes or scripts. Put the text in `locale/ui.csv` with its Korean and a temporary English (`note`: en 임시 번역).
- Write every key in full. `tests/test_locale.gd` reads string literals, so a key built by joining strings is not found.
- Text built in code must be built again when the language changes (`NOTIFICATION_TRANSLATION_CHANGED`; see `_relabel()` in `scenes/gameplay.gd`).
- The words for data rows (documents, fields, reasons, origins, species, names, the notebook, missions) are in `locale/` too, keyed by the row's id (`GameData.TEXT_KEYS`: `origin.philonia`, `reason.name_mismatch`). `GameData` looks them up when asked, so they follow the language.

## The files
`Locale` reads every CSV in `locale/`. Columns: `key,ko,en,...,note`.

- `ui.csv`: menus, buttons, formats.
- `content.csv`: the words for data rows: `document.*`, `field.*`, `reason.*`, `origin.*`, `species.*`, `notebook_page.<n>`, `notebook_rule.*`, `mission.*`.
- `names.csv`: `name.*`, the name parts.

Rules:
- Every id in `data/` needs its key here, or loading `data/` fails and names the key to add.
- Keys look like `area.name`.
- Korean is the original and must be filled in. An empty cell in another language shows the Korean and is listed as missing, not an error.
- Placeholders like `{date}` must be the same in every language, in any order.
- On an error the old texts stay in use and the line is reported. F5 rereads them.
- Each CSV needs a `.csv.import` with `importer="keep"`, like `data/`.

## What the tests refuse
`tests/test_locale.gd` fails on: Korean in `scenes/`, `core/`, `autoload/` or `ui/`; a key named in code that is missing from `locale/`; Korean in `data/*.csv` outside `note` columns.

## Languages
`ko`, `en`, and `pseudo` (the Korean, longer and bracketed, for finding text that overflows). UI tests always run in Korean.
