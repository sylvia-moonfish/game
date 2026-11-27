#!/usr/bin/env python3
"""The knowledge base in docs/: Claude's memory, in three compartments that never link to each other.

    docs/programmer/   the code: how it is built, standards, ADRs, old build plans
    docs/designer/     the game design: rules, systems, art prompts
    docs/writer/       the world and the story
    docs/agents/       what the engineering skills read (shared)

    python tools/kb.py index                     # rewrite docs/INDEX.md and each compartment's INDEX.md from the summaries
    python tools/kb.py find writer 엠브릴 통로     # one compartment's pages about all the words, best first, with the lines
    python tools/kb.py toc docs/writer/lore/엠브릴.md   # a page's sections with line ranges
    python tools/kb.py check                     # summaries, links, compartment walls, glossary terms, page sizes, a stale index

A page is a Markdown file under docs/ that starts with:

    ---
    summary: one line saying what the page holds
    keywords: [words, someone, might, search]
    category: optional; the index groups an area's pages by it
    ---

Links are [[page]], [[page#section]], [[page|shown text]] (the file's name without .md,
which must be unique in docs/) or ordinary relative Markdown links. A link never leaves its
compartment. The one exception: each compartment's GLOSSARY.md is a part of one glossary, so the
three may link to each other, by path (they share a name). The rules for writing pages are in
CLAUDE.md, "Memory".
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
INDEX = DOCS / "INDEX.md"
# The compartments, each with what it holds. A page links only inside its own.
COMPARTMENTS = [
    ("programmer", "The code: how the game is built, coding standards, decisions about code"),
    ("designer", "The game design: rules, systems, structure, art prompts"),
    ("writer", "The world and this game's story"),
]
SHARED = ("agents",)  # read from every compartment; walled off from none
# Folders inside a compartment in the order its index lists them, each with what it holds.
AREAS = [
    ("", "This compartment's part of the one glossary"),
    ("code", "How the game is built: standards, screens, systems, data tables, dev tools"),
    ("design", "Game design that is decided: rules, systems, structure"),
    ("story", "This game's story: premise, factions, characters, storylines, endings"),
    ("lore", "The world: peoples, nations, places, organisations, principles, naming"),
    ("plans", "Build plans from before the issue tracker, each with the user's decisions"),
    ("art", "Art style, image prompts, the list of generated assets"),
    ("open", "Everything in this compartment not decided yet"),
    ("adr", "Decisions about code and programming, one per file, kept even when superseded"),
    ("agents", "What the engineering skills read: the issue tracker, the triage labels, the domain docs"),
]
# Areas written in the engineering skills' own formats: no summary lines, the title says what the page holds.
PLAIN = ("adr", "agents")
RECORDS = ("plans",)  # records of a moment: kept whole, ranked below the living pages
LISTS = ("open",)  # pages that are lists of items, read a section at a time
MAX_LINES = 250  # a longer page is worth splitting
MAX_SUMMARY = 420
OWN_INDEX = 20  # an area with more pages than this gets its own INDEX.md
# One glossary in three files, one per compartment (the root GLOSSARY-MAP.md lists them): a
# compartment reads its own whole and looks words up in the other two. The one name several
# pages may share, a list read an entry at a time. Link to one by path, not [[GLOSSARY]]. A
# term is defined in one of the three only.
GLOSSARY = "GLOSSARY"
TERM = re.compile(r"^\*\*(.+?)\*\*:\s*$")

WIKI_LINK = re.compile(r"\[\[([^\]\|#]+)(?:#([^\]\|]+))?(?:\|[^\]]*)?\]\]")
MD_LINK = re.compile(r"\]\(([^)\s]+?\.md)(?:#[^)]*)?\)")
HEADING = re.compile(r"^(#{1,6})\s+(.*?)\s*$")


class Page:
    def __init__(self, path: Path):
        self.path = path
        self.rel = path.relative_to(ROOT).as_posix()
        parts = path.relative_to(DOCS).parts
        self.comp = parts[0] if len(parts) > 1 else ""
        self.area = parts[1] if len(parts) > 2 else (self.comp if self.comp in SHARED else "")
        self.stem = path.stem
        self.lines = path.read_text(encoding="utf-8").splitlines()
        self.meta: dict[str, str] = {}
        self.body_start = 0
        if self.lines and self.lines[0].strip() == "---":
            for i in range(1, len(self.lines)):
                if self.lines[i].strip() == "---":
                    self.body_start = i + 1
                    break
                key, sep, value = self.lines[i].partition(":")
                if sep and not key.startswith(" "):
                    self.meta[key.strip()] = value.strip()
        self.summary = self.meta.get("summary", "") or (self.title() if self.area in PLAIN and self.title() != self.stem else "")
        self.category = self.meta.get("category", "")
        self.keywords = [k.strip() for k in self.meta.get("keywords", "").strip("[]").split(",") if k.strip()]

    def headings(self) -> list[tuple[int, int, str]]:
        """(level, line number from 1, text) for each heading outside code fences."""
        found = []
        fenced = False
        for n, line in enumerate(self.lines[self.body_start:], self.body_start + 1):
            if line.lstrip().startswith("```"):
                fenced = not fenced
            m = None if fenced else HEADING.match(line)
            if m:
                found.append((len(m.group(1)), n, m.group(2)))
        return found

    def title(self) -> str:
        for level, _, text in self.headings():
            if level == 1:
                return text
        return self.stem

    def prose(self) -> list[tuple[int, str]]:
        """The body's lines without code (fences and `spans`), for reading links."""
        out = []
        fenced = False
        for n, line in enumerate(self.lines[self.body_start:], self.body_start + 1):
            if line.lstrip().startswith("```"):
                fenced = not fenced
                continue
            if not fenced:
                out.append((n, re.sub(r"`[^`]*`", "", line)))
        return out


def pages() -> list[Page]:
    return [Page(p) for p in sorted(DOCS.rglob("*.md")) if p.name != INDEX.name]


def walled(page: Page, target: Page) -> bool:
    """True when a link from page to target crosses a compartment wall."""
    if page.comp == target.comp or page.comp in SHARED or target.comp in SHARED:
        return False
    return not (page.stem == GLOSSARY and target.stem == GLOSSARY)


def area_order(page: Page) -> tuple[int, str, str]:
    names = [a for a, _ in AREAS]
    return (names.index(page.area) if page.area in names else len(names), page.category, page.rel)


def index_lines(area_pages: list[Page], base: Path) -> list[str]:
    out = []
    category = ""
    for page in area_pages:
        if page.category != category:
            category = page.category
            out += ["", "### %s" % category, ""]
        link = page.path.relative_to(base).as_posix().replace(" ", "%20")
        out.append("- [%s](%s): %s" % (page.stem, link, page.summary or "(no summary)"))
    return out


def index_files(all_pages: list[Page]) -> dict[Path, str]:
    """docs/INDEX.md (the compartments), docs/<compartment>/INDEX.md (its pages), and an INDEX.md for each area too big to list there."""
    files: dict[Path, str] = {}
    note = "Written by `python tools/kb.py index`; never edit it by hand."
    about = dict(AREAS)
    top = [
        "# Index of docs/",
        "",
        note + " Three compartments, each with its own index; work in one and read another only with the user's word.",
        "The glossary is one, kept in three files: read your compartment's whole and look words up in the other two (`GLOSSARY-MAP.md`).",
        "",
    ]
    for comp, holds in COMPARTMENTS:
        comp_pages = sorted([p for p in all_pages if p.comp == comp], key=area_order)
        top.append("- [%s](%s/INDEX.md): %s. %d pages." % (comp, comp, holds, len(comp_pages)))
        base = DOCS / comp
        out = [
            "# Index of docs/%s/" % comp,
            "",
            note + " %s. One line per page: what it holds." % holds,
            "Find by word with `python tools/kb.py find %s WORD ...`, then read only the section you need (`kb.py toc PAGE`)." % comp,
        ]
        areas: list[str] = []
        for page in comp_pages:
            if page.area not in areas:
                areas.append(page.area)
        for area in areas:
            area_pages = [p for p in comp_pages if p.area == area]
            out += ["", "## %s" % (area or "glossary"), ""]
            if area in about:
                out += [about[area] + ".", ""]
            if len(area_pages) <= OWN_INDEX:
                lines = index_lines(area_pages, base)
                out += lines[1:] if lines and lines[0] == "" else lines
                continue
            counts: dict[str, int] = {}
            for p in area_pages:
                counts[p.category or "기타"] = counts.get(p.category or "기타", 0) + 1
            out.append("%d pages, listed in [%s/INDEX.md](%s/INDEX.md): %s." % (
                len(area_pages), area, area, ", ".join("%s %d" % c for c in counts.items())))
            own = ["# Index of docs/%s/%s/" % (comp, area), "", "%s %s." % (note, about.get(area, ""))]
            files[base / area / "INDEX.md"] = "\n".join(own + index_lines(area_pages, base / area)) + "\n"
        files[base / "INDEX.md"] = "\n".join(out) + "\n"
    for comp in SHARED:
        top += ["", "## %s" % comp, "", about.get(comp, "") + ".", ""]
        top += index_lines(sorted([p for p in all_pages if p.comp == comp], key=area_order), DOCS)
    files[INDEX] = "\n".join(top) + "\n"
    return files


def cmd_index() -> int:
    all_pages = pages()
    for path, text in index_files(all_pages).items():
        path.write_text(text, encoding="utf-8", newline="\n")
        print("%s" % path.relative_to(ROOT).as_posix())
    print("%d pages" % len(all_pages))
    return 0


def cmd_find(words: list[str]) -> int:
    names = [c for c, _ in COMPARTMENTS]
    if len(words) < 2 or words[0] not in names:
        print("usage: kb.py find %s WORD ..." % "|".join(names))
        return 1
    comp, words = words[0], [w.lower() for w in words[1:]]
    scored = []
    for page in pages():
        if page.comp != comp:
            continue
        head = " ".join([page.stem, page.title()]).lower()
        keys = " ".join(page.keywords).lower()
        summary = page.summary.lower()
        body = [(n, line) for n, line in enumerate(page.lines[page.body_start:], page.body_start + 1)]
        score = 0
        hit_all = True
        for w in words:
            in_body = sum(1 for _, line in body if w in line.lower())
            s = 10 * (w in head) + 8 * (w in keys) + 5 * (w in summary) + min(in_body, 5)
            hit_all = hit_all and s > 0
            score += s
        if score:
            if page.area in RECORDS:
                score = (score + 2) // 3
            scored.append((hit_all, score, page, body))
    if not scored:
        print("nothing found for: " + " ".join(words))
        return 0
    if any(hit for hit, _, _, _ in scored):
        scored = [s for s in scored if s[0]]
    scored.sort(key=lambda s: -s[1])
    for _, score, page, body in scored[:12]:
        print("%s  (%d)\n    %s" % (page.rel, score, page.summary))
        section = ""
        shown = 0
        for n, line in body:
            m = HEADING.match(line)
            if m:
                section = m.group(2)
            if shown < 4 and any(w in line.lower() for w in words):
                text = line.strip()
                print("    L%d [%s] %s" % (n, section, text if len(text) <= 150 else text[:147] + "..."))
                shown += 1
    if len(scored) > 12:
        print("... and %d more pages" % (len(scored) - 12))
    return 0


def find_page(name: str, all_pages: list[Page]) -> Page | None:
    wanted = Path(name)
    for page in all_pages:
        if page.path == (ROOT / wanted).resolve() or page.path == (DOCS / wanted).resolve():
            return page
    matches = [p for p in all_pages if p.stem == wanted.stem]
    return matches[0] if len(matches) == 1 else None


def cmd_toc(name: str) -> int:
    page = find_page(name, pages())
    if page is None:
        print("no single page called '%s'" % name)
        return 1
    heads = page.headings()
    print("%s (%d lines)\n    %s" % (page.rel, len(page.lines), page.summary))
    for i, (level, n, text) in enumerate(heads):
        end = len(page.lines)
        for later_level, later_n, _ in heads[i + 1:]:
            if later_level <= level:
                end = later_n - 1
                break
        print("%s%s  L%d-%d" % ("  " * (level - 1), text, n, end))
    return 0


def cmd_check() -> int:
    all_pages = pages()
    errors: list[str] = []
    warnings: list[str] = []
    by_stem: dict[str, list[Page]] = {}
    by_path = {page.path.resolve(): page for page in all_pages}
    for page in all_pages:
        by_stem.setdefault(page.stem, []).append(page)
    for stem, same in by_stem.items():
        if len(same) > 1 and stem != GLOSSARY:
            errors.append("two pages are called '%s': %s" % (stem, ", ".join(p.rel for p in same)))
    for page in all_pages:
        if page.comp not in [c for c, _ in COMPARTMENTS] + list(SHARED):
            errors.append("%s: outside the compartments; move it into docs/programmer/, docs/designer/ or docs/writer/" % page.rel)
        if not page.summary:
            errors.append("%s: no summary (add the --- summary: ... --- lines at its top)" % page.rel)
        elif len(page.summary) > MAX_SUMMARY:
            warnings.append("%s: the summary is %d characters; keep it to one line under %d" % (page.rel, len(page.summary), MAX_SUMMARY))
        if len(page.lines) > MAX_LINES and page.area not in RECORDS + LISTS + PLAIN and page.stem != GLOSSARY:
            warnings.append("%s: %d lines; split it into pages of one subject each" % (page.rel, len(page.lines)))
        for n, line in page.prose():
            for m in WIKI_LINK.finditer(line):
                target = by_stem.get(m.group(1).strip(), [])
                if len(target) != 1:
                    errors.append("%s:%d: [[%s]] names no page" % (page.rel, n, m.group(1)))
                elif walled(page, target[0]):
                    errors.append("%s:%d: [[%s]] leaves the %s compartment for %s; write the name without a link" % (page.rel, n, m.group(1), page.comp, target[0].comp))
                elif m.group(2) and m.group(2).strip() not in [h[2] for h in target[0].headings()]:
                    errors.append("%s:%d: [[%s#%s]]: no such section" % (page.rel, n, m.group(1), m.group(2)))
            for m in MD_LINK.finditer(line):
                href = m.group(1).replace("%20", " ")
                if "://" not in href and not (page.path.parent / href).exists():
                    errors.append("%s:%d: the link to %s leads nowhere" % (page.rel, n, href))
                elif "://" not in href:
                    there = by_path.get((page.path.parent / href).resolve())
                    if there is not None and walled(page, there):
                        errors.append("%s:%d: the link to %s leaves the %s compartment for %s" % (page.rel, n, href, page.comp, there.comp))
    terms: dict[str, Page] = {}
    for page in all_pages:
        if page.stem != GLOSSARY:
            continue
        for n, line in enumerate(page.lines, 1):
            m = TERM.match(line)
            if not m:
                continue
            if m.group(1) in terms:
                warnings.append("%s:%d: the term '%s' is already in %s; the three files are one glossary" % (page.rel, n, m.group(1), terms[m.group(1)].rel))
            terms.setdefault(m.group(1), page)
    for path, text in index_files(all_pages).items():
        if not path.exists() or path.read_text(encoding="utf-8") != text:
            errors.append("%s is out of date: run python tools/kb.py index" % path.relative_to(ROOT).as_posix())
    for w in warnings:
        print("warning: " + w)
    for e in errors:
        print("ERROR: " + e)
    print("%d pages, %d errors, %d warnings" % (len(all_pages), len(errors), len(warnings)))
    return 1 if errors else 0


def main() -> int:
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8")
    args = sys.argv[1:]
    if args[:1] == ["index"]:
        return cmd_index()
    if args[:1] == ["find"]:
        return cmd_find(args[1:])
    if args[:1] == ["toc"] and len(args) == 2:
        return cmd_toc(args[1])
    if args[:1] == ["check"]:
        return cmd_check()
    print(__doc__)
    return 1


if __name__ == "__main__":
    sys.exit(main())
