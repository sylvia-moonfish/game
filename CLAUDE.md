# Checkpoint (working title)

Single-player 2D game for Steam: document inspection in the style of *Papers, Please* plus management simulation. On-screen title: 노에라 인력 사무소. Godot 4.7 (standard build), typed GDScript, 640×360 pixel art.

## How we build

Work moves through the engineering skills (`mattpocock-skills`): `/grill-with-docs` to settle a piece, `/to-spec` to publish it as a spec, `/to-tickets` to cut it into tickets, `/implement` to build one ticket with `/tdd` and `/code-review`. A spec covers the next stretch of play, not the whole game. A ticket is one small vertical slice; after each, show it working (a screenshot) and stop for the user's go-ahead. Running `/implement` is the user's word to commit that ticket; nothing else is committed or pushed unless the user says so. Ask the user about anything undecided. Reply in Korean.

The world, the story and the design are decided in conversation, and `docs/` is where they are kept. What `docs/designer/` says about something not built yet is background until a spec takes it up; where a page and the build or the user's latest word differ, the page is the one to fix.

## Compartments

`docs/` is your memory of this project, in three compartments. They are three people on one team: each keeps their own memory, and none keeps track of where their knowledge sits in another's.

| Compartment | Who | Holds | Written in |
|---|---|---|---|
| `docs/programmer/` | the programmer | `code/` (how each screen and system is built, and the coding standards), `adr/` (decisions about code, one per file), `plans/` (build plans from before the issue tracker; a new plan is a spec on the tracker) | English (`plans/` in Korean) |
| `docs/designer/` | the game designer | `design/` (decided rules, systems, structure), `art/` (art style, image prompts, the list of AI-generated assets for Steam's disclosure), `open/` (design not decided yet) | Korean |
| `docs/writer/` | the writer | `lore/` (the world: peoples, nations, places, organisations, principles; `이름 등록부`, the naming guides `작명 가이드 - ...`, `calendar.json`), `story/` (this game's story: premise, factions, characters, storylines, endings), `open/` (world, names and story not decided yet) | Korean |

`docs/agents/` (what the engineering skills read: the issue tracker, the triage labels, the domain docs) is shared and belongs to none.

1. **Work in one compartment.** The user says which when a piece of work starts ("이건 game designer의 일입니다"). If they haven't and it isn't plain, ask. Read and write that compartment's pages only.
2. **Another compartment is another person.** When the work needs what another one knows, ask the user first; on their yes, read there (`kb.py find`), use what you learn in the session, and write nothing that points at it.
3. **No links across compartments.** No `[[link]]`, Markdown link or file path from a page in one compartment to a page, or to code, in another. Name the thing in plain words instead. `python tools/kb.py check` fails on a link that crosses.
4. **The glossary is the one exception: it is one glossary in three files**, `docs/programmer/GLOSSARY.md`, `docs/designer/GLOSSARY.md` and `docs/writer/GLOSSARY.md` (listed in the root `GLOSSARY-MAP.md`). Before any work, read your compartment's file whole; look a word from another side up in its file (search for the term, read that entry only). A term is defined in one file only, the one whose compartment owns it: "ticket" and "snapshot" with the programmer, "임무" and "판정" with the designer, "필로니아 공화국" with the writer. The three files may link to each other, by path, never `[[GLOSSARY]]`.
5. **A spec carries a design to the programmer.** It states the rules it needs in full, so the programmer builds from the spec and the tickets, not from `docs/designer/`.
6. **Before touching code, read `docs/programmer/code/standards.md`**: the architecture rules that keep snapshots and replays working, the working loop, the conventions. `scenes/`, `core/` and `tests/` each have a short `CLAUDE.md` that is loaded when you work there and points at the right pages.

## Memory

What is only in the chat is lost, so anything decided goes into a page. Only this file is always loaded; everything else you find when you need it.

**Finding** (do this before answering or building anything that touches your compartment's subject):
1. Read your compartment's glossary; look up in the other two the words you meet from their side.
2. `python tools/kb.py find COMPARTMENT WORD ...` (`programmer`, `designer` or `writer`): that compartment's pages about those words, best first, with the matching lines. Or read `docs/<compartment>/INDEX.md`: one line per page (a big folder is listed in its own file, such as `docs/writer/lore/INDEX.md`).
3. `python tools/kb.py toc PAGE`: a page's sections with line ranges. Read only the section you need.
4. Follow a link only when the answer depends on it.

**Writing:**
1. **In the same turn.** When the user decides something, or you build or change something, write it into its page before the turn ends. No separate step, no asking first.
2. **Only what is decided.** The user's statements are decisions. Your own ideas and options are not, until the user picks one. Something tentative ("아마", "A나 B") or still open goes in the compartment's `open/`, never into a page as fact. When an open item is decided, delete it there and write the fact on its page.
3. **Never invent.** No new names, events, causes, numbers or dates. If a page needs something the user hasn't decided, ask, or note it in `open/`.
4. **The user's latest word wins.** Replace the old text everywhere it stands; don't keep the old version or a history (git has it). If it is unclear whether a new statement replaces an old one, ask. The one exception is an ADR: an overturned ADR stays, marked `superseded by ADR-NNNN`.
5. **One fact, one place.** Write it on the page that owns it and link to it from elsewhere in the same compartment (`[[page]]`, `[[page#section]]`).
6. **Say what is true, not how it was discussed.** Programmer pages say what can't be read quickly from the code and don't repeat it. ADRs are for code and programming only: writing, story, lore and game-design decisions never get one.
7. **Small pages, one subject each.** Split a page that passes about 250 lines. Short sentences, lists and tables: written for you to scan, not for publication.
8. **A hidden truth** (something true in the world that the people in it don't know) goes in a `> [!진상]` callout that says who knows it.
9. **Every page starts with** `summary:` (one line: what the page holds, not the facts themselves) and `keywords:` (other names and words someone would search). Lore and story pages also have `category:`. Keep them true when the page changes. Pages in `adr/` and `docs/agents/` have no such lines; their title says what they hold.
10. **A new or changed name** also changes its entry in `docs/writer/GLOSSARY.md` and its line in `docs/writer/lore/이름 등록부.md`; a new kind of name follows that culture's naming guide. A new or changed design term changes its entry in `docs/designer/GLOSSARY.md`; a new or changed term for the code or the work on it, in `docs/programmer/GLOSSARY.md`.
11. After adding, renaming or re-summarising a page: `python tools/kb.py index`, then `python tools/kb.py check`.

## Agent skills

### Issue tracker

Issues, specs and tickets are GitHub issues in `sylvia-moonfish/game`, through the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

The five default labels: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Three compartments and one glossary in three files, listed in the root `GLOSSARY-MAP.md`. No root `GLOSSARY.md`. ADRs in `docs/programmer/adr/`, for code only. See `docs/agents/domain.md`.

## Art

The user generates images with their own tool. Build with placeholder boxes first; the designer then hands the user an image-generation prompt for each asset (exact pixel size, transparency, shared style): `docs/designer/art/prompts.md`.
