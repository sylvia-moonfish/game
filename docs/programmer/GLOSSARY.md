---
summary: The programmer's part of the one glossary, the words for building the game (spec, ticket, action, tick, scenario, snapshot, bridge); read together with the designer's and the writer's parts.
keywords: [glossary, terms, vocabulary, programmer, spec, ticket, action, tick, scenario, snapshot, bridge, 용어집, 용어]
---
# Programming

The words for building the game: the code, its tools and the work on it. This is one part of a single glossary kept in three files; the other parts are [the designer's](../designer/GLOSSARY.md) (rules and systems) and [the writer's](../writer/GLOSSARY.md) (names in the world). Read this part whole before any work on the code; look a word from another side up in its part. A term is defined in one part only.

## Language

### The work

**Spec**:
A GitHub issue that says what the next stretch of play is to be, published by `/to-spec`.

**Ticket**:
A GitHub issue for one small vertical slice of a **spec**, cut by `/to-tickets` and built by `/implement`.

### The simulation

**Action**:
A named change to the state, the only way the state changes. Run with `Game.do_action(type, args)`.

**Tick**:
One step of game time, 0.1 s. Time moves only in ticks.

**Snapshot**:
The whole state written as one JSON file. Saves and **scenarios** use the same format.

**Scenario**:
A **snapshot** of one situation, kept in `scenarios/` and named after it, used to reproduce, screenshot and test that moment.

### Dev tools

**Bridge**:
The debug server in a running game (port 7777) that takes commands from `tools/gd.py`.
