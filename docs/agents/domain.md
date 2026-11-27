# Domain Docs

How the engineering skills should consume this repo's domain documentation. `docs/` is three compartments that never link to each other, like three people on a team: `docs/programmer/` (the code), `docs/designer/` (the game design) and `docs/writer/` (the world and the story). The rules are in `CLAUDE.md`, "Compartments".

## Before exploring, read these

- **Which compartment the work is in.** The user says so. If they haven't, ask.
- **Your compartment's glossary, whole.** Look a word from another side up in its file (search for the term, read that entry only). `GLOSSARY-MAP.md` at the repo root points at the three; together they are one glossary:
  - `docs/programmer/GLOSSARY.md` (Programming): the words for the code, its tools and the work on it.
  - `docs/designer/GLOSSARY.md` (게임 설계): the rules and systems.
  - `docs/writer/GLOSSARY.md` (세계관과 이야기): every name in the world.
- **Only your compartment's pages**, found with `python tools/kb.py find COMPARTMENT WORD ...` or its `docs/<compartment>/INDEX.md`.
- **In the programmer compartment:** `docs/programmer/code/standards.md`, and the ADRs in `docs/programmer/adr/` that touch the area.

Another compartment's pages are read only after asking the user and getting a yes. What is learnt there is used in the session; no link to it is written.

There is no root `GLOSSARY.md`, and none is to be created: a new term goes into the `GLOSSARY.md` of the compartment that owns it.

## File structure

```
/
├── GLOSSARY-MAP.md
├── docs/
│   ├── programmer/
│   │   ├── GLOSSARY.md       ← Programming
│   │   ├── code/             ← how it is built; standards.md
│   │   ├── adr/              ← code and programming decisions only
│   │   └── plans/            ← build plans from before the issue tracker
│   ├── designer/
│   │   ├── GLOSSARY.md       ← 게임 설계
│   │   ├── design/           ← decided rules and systems
│   │   ├── art/              ← image prompts
│   │   └── open/             ← design not decided yet
│   ├── writer/
│   │   ├── GLOSSARY.md       ← 세계관과 이야기
│   │   ├── lore/             ← the world; 이름 등록부.md, 작명 가이드 - ...md
│   │   ├── story/            ← this game's story
│   │   └── open/             ← world, names and story not decided yet
│   └── agents/               ← this folder, shared by all three
└── core/, scenes/, ui/, ...
```

## Use the glossary's vocabulary

When your output names a domain concept (in an issue title, a refactor proposal, a hypothesis, a test name), use the term as defined in the glossary. Don't drift to synonyms the glossary explicitly avoids.

If the concept you need isn't in the glossary yet, that's a signal: either you're inventing language the project doesn't use (reconsider) or there's a real gap (note it for `/domain-modeling`).

A new name in the world is never invented by a skill. The user decides it; it follows that culture's naming guide (`docs/writer/lore/작명 가이드 - ...md`), and it gets an entry in `docs/writer/GLOSSARY.md` and a line in `docs/writer/lore/이름 등록부.md`.

## Where a grilling session writes

- A resolved term: the `GLOSSARY.md` of the compartment that owns it, in the format the `/domain-modeling` skill gives.
- A decided fact: the page that owns it, inside the session's compartment (`CLAUDE.md`, "Memory").
- Something still open: that compartment's `open/` folder, never a page as fact.
- A code decision that meets the ADR bar: `docs/programmer/adr/`.

## Specs carry work between compartments

A spec on the issue tracker is how a design reaches the programmer. It states the rules it needs in full, in the glossary's words, so the programmer builds from the spec and does not read `docs/designer/`.

## ADRs are for code only

An ADR records a decision about code and programming: architecture, technology, how systems are built. Writing, story, lore and game-design decisions never get an ADR; they are written as facts on their own pages, without a history.

## Flag ADR conflicts

If your output contradicts an existing ADR, surface it explicitly rather than silently overriding:

> _Contradicts ADR-0003 (deterministic simulation), but worth reopening because…_
