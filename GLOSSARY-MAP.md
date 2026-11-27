# Glossary Map

The glossary is one. It is kept in three files, one per compartment of `docs/`, so that each term has an owner. Read your compartment's file whole before any work; look a word from another side up in its file.

## Contexts

- [Programming](./docs/programmer/GLOSSARY.md): the words for building the game: the code, its tools, the work on it (spec, ticket, action, snapshot).
- [게임 설계](./docs/designer/GLOSSARY.md): 게임의 규칙과 시스템을 말하는 용어(일꾼, 임무, 판정).
- [세계관과 이야기](./docs/writer/GLOSSARY.md): 세계 안의 이름과 용어(필로니아 공화국, 엠브릴).

## Relationships

- **One glossary, three owners.** A term is defined in exactly one file: the one whose compartment it belongs to. `python tools/kb.py check` warns when a term stands in two.
- **The glossary is the only thing the compartments share.** The three files may link to each other. No other page links across compartments (`CLAUDE.md`, "Compartments").
- **세계관과 이야기**: 이름의 원어 철자와 어원은 `docs/writer/lore/이름 등록부.md`에, 이름을 짓는 규칙은 `docs/writer/lore/작명 가이드 - ...md`에 있다.
