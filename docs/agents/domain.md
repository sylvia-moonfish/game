# Domain Docs

How the engineering skills should consume this repo's domain documentation when exploring the codebase. This repo has two contexts: the game's design (what the code builds) and the world and story (literature the game shows).

## Before exploring, read these

- **`GLOSSARY-MAP.md`** at the repo root. It points at one `GLOSSARY.md` per context:
  - `docs/design/GLOSSARY.md` (게임 설계): the vocabulary for code, test names, specs and tickets.
  - `docs/lore/GLOSSARY.md` (세계관과 이야기): every name in the world. Read it when the work shows or writes in-world text.
- **`docs/adr/`**: read ADRs that touch the area you're about to work in.
- **The page for the area**, found with `python tools/kb.py find WORD ...`: `docs/code/` (how a screen or system is built), `docs/design/` (decided rules), `docs/story/` and `docs/lore/` (source material for anything the game says). `CLAUDE.md`, "Memory", has the rules.

There is no root `GLOSSARY.md`, and none is to be created: a new term goes into the context's own `GLOSSARY.md`.

## File structure

```
/
├── GLOSSARY-MAP.md
├── docs/
│   ├── adr/                  ← code and programming decisions only
│   ├── agents/               ← this folder
│   ├── design/GLOSSARY.md    ← 게임 설계
│   ├── lore/GLOSSARY.md      ← 세계관과 이야기
│   ├── lore/이름 등록부.md     ← each name's spelling, culture and etymology
│   └── open/                 ← everything not decided yet
└── core/, scenes/, ui/, ...
```

## Use the glossary's vocabulary

When your output names a domain concept (in an issue title, a refactor proposal, a hypothesis, a test name), use the term as defined in the context's `GLOSSARY.md`. Don't drift to synonyms the glossary explicitly avoids.

If the concept you need isn't in the glossary yet, that's a signal: either you're inventing language the project doesn't use (reconsider) or there's a real gap (note it for `/domain-modeling`).

A new name in the world is never invented by a skill. The user decides it; it follows that culture's naming guide (`docs/lore/작명 가이드 - ...md`), and it gets an entry in `docs/lore/GLOSSARY.md` and a line in `docs/lore/이름 등록부.md`.

## Where a grilling session writes

- A resolved term: the context's `GLOSSARY.md`, in the format the `/domain-modeling` skill gives.
- A decided fact about the design, the story or the world: the page that owns it (`CLAUDE.md`, "Memory").
- Something still open: `docs/open/`, never a page as fact.
- A code decision that meets the ADR bar: `docs/adr/`.

## ADRs are for code only

An ADR records a decision about code and programming: architecture, technology, how systems are built. Writing, story, lore and game-design decisions never get an ADR; they are written as facts on their own pages, without a history.

## Flag ADR conflicts

If your output contradicts an existing ADR, surface it explicitly rather than silently overriding:

> _Contradicts ADR-0003 (deterministic simulation), but worth reopening because…_
