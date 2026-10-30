"""The Data Desk's file handling, without the web server: reading the CSVs, applying edits and
saving them safely. Standard library only.

A file keeps every record's raw text, so saving changes only the records that were edited:
their BOM, line endings, quoting and order all stay as they were.
"""

import csv
import hashlib
import io
import json
import re
from pathlib import Path

BOM = "\ufeff"
SCHEMA_PATH = Path(__file__).resolve().parent / "schema.json"


class CsvFile:
    def __init__(self, text):
        self.bom = text.startswith(BOM)
        body = text[1:] if self.bom else text
        self.eol = "\r\n" if "\r\n" in body else "\n"
        lines = re.findall(r"[^\n]*\n|[^\n]+$", body)
        self.records = []  # [{"raw": str, "cells": [str]}], the header first; blank lines kept
        reader = csv.reader(lines)
        consumed = 0
        for cells in reader:
            self.records.append({"raw": "".join(lines[consumed:reader.line_num]), "cells": cells})
            consumed = reader.line_num

    @property
    def header(self):
        return self.records[0]["cells"] if self.records else []

    def data_rows(self):
        """(row number, record) for each non-blank record after the header. Row 0 is line 2's."""
        return [(i - 1, r) for i, r in enumerate(self.records) if i > 0 and r["cells"]]

    def cell(self, row, column):
        cells = self.records[row + 1]["cells"]
        i = self.header.index(column)
        return cells[i] if i < len(cells) else ""

    def set_cell(self, row, column, value):
        """Changes one cell; a record whose value doesn't change keeps its raw text."""
        record = self.records[row + 1]
        i = self.header.index(column)
        cells = record["cells"]
        if (cells[i] if i < len(cells) else "") == value:
            return False
        cells.extend([""] * (i + 1 - len(cells)))
        cells[i] = value
        out = io.StringIO()
        ending = self.eol if record["raw"].endswith("\n") else ""
        csv.writer(out, lineterminator=ending).writerow(cells)
        record["raw"] = out.getvalue()
        return True

    def text(self):
        return (BOM if self.bom else "") + "".join(r["raw"] for r in self.records)


def read_text(path):
    # newline="" keeps the line endings exactly as they are in the file.
    with open(path, encoding="utf-8", newline="") as f:
        return f.read()


def write_text(path, text):
    """Replaces the file whole, so a crash can't leave half a file."""
    temp = Path(str(path) + ".tmp")
    with open(temp, "w", encoding="utf-8", newline="") as f:
        f.write(text)
    temp.replace(path)


def text_hash(text):
    return hashlib.sha256(text.encode("utf-8")).hexdigest()


def load_schema():
    return json.loads(SCHEMA_PATH.read_text(encoding="utf-8"))


def schema_files(schema):
    files = list(schema["locale"])
    for table in schema["tables"].values():
        files.append(table["file"])
    return files


class Conflict(Exception):
    """A file changed on disk after the tool read it."""


class BadEdit(Exception):
    pass


class Desk:
    """`check` runs the game's own validation: () -> {"ok", "errors", "missing"}.
    `reload` shows saved changes in a running game: (texts_only) -> str or None."""

    def __init__(self, root, check, reload):
        self.root = Path(root)
        self.schema = load_schema()
        self.files = schema_files(self.schema)
        self.check = check
        self.reload = reload

    def snapshot(self):
        """Everything the page shows."""
        out = {}
        for rel in self.files:
            text = read_text(self.root / rel)
            f = CsvFile(text)
            out[rel] = {
                "header": f.header,
                "rows": [{"row": row, "cells": dict(zip(f.header, r["cells"] + [""] * len(f.header)))} for row, r in f.data_rows()],
                "hash": text_hash(text),
            }
        return {"schema": self.schema, "files": out}

    def _apply(self, edits, hashes):
        """{file: (old text, new text)} for the files `edits` really change. Checks the edits and
        that no file changed since the page read it."""
        by_file = {}
        for e in edits:
            rel = e.get("file")
            if rel not in self.files:
                raise BadEdit(f"'{rel}' is not a file this tool edits.")
            by_file.setdefault(rel, []).append(e)
        out = {}
        conflicts = []
        for rel, file_edits in by_file.items():
            old = read_text(self.root / rel)
            if hashes.get(rel) != text_hash(old):
                conflicts.append(rel)
                continue
            f = CsvFile(old)
            rows = {row for row, _ in f.data_rows()}
            for e in file_edits:
                if e.get("row") not in rows or e.get("column") not in f.header:
                    raise BadEdit(f"{rel} has no cell at row {e.get('row')}, column '{e.get('column')}'.")
                if not isinstance(e.get("value"), str):
                    raise BadEdit("A cell's value must be text.")
                f.set_cell(e["row"], e["column"], e["value"])
            new = f.text()
            if new != old:
                out[rel] = (old, new)
        if conflicts:
            raise Conflict(", ".join(conflicts))
        return out

    def preview(self, edits, hashes):
        """What saving would change: [{"file", "column", "key", "old", "new"}]."""
        changes = []
        applied = self._apply(edits, hashes)
        for rel, (old, new) in applied.items():
            before = CsvFile(old)
            after = CsvFile(new)
            for row, record in before.data_rows():
                for column in before.header:
                    a, b = before.cell(row, column), after.cell(row, column)
                    if a != b:
                        changes.append({"file": rel, "key": record["cells"][0], "column": column, "old": a, "new": b})
        return changes

    def save(self, edits, hashes):
        """Writes the edits, then runs the game's check. If it fails, every file goes back as it
        was. Returns {"ok", "errors", "missing", "saved": [files], "reloaded"}."""
        applied = self._apply(edits, hashes)
        if not applied:
            return {"ok": True, "errors": [], "missing": [], "saved": [], "reloaded": None}
        for rel, (_old, new) in applied.items():
            write_text(self.root / rel, new)
        try:
            result = self.check()
        except Exception as e:  # The check couldn't run at all: don't keep what wasn't checked.
            result = {"ok": False, "errors": [f"The game's check didn't run: {e}"], "missing": []}
        if not result["ok"]:
            for rel, (old, _new) in applied.items():
                write_text(self.root / rel, old)
            return {"ok": False, "errors": result["errors"], "missing": result.get("missing", []), "saved": [], "reloaded": None}
        texts_only = all(rel in self.schema["locale"] for rel in applied)
        return {"ok": True, "errors": [], "missing": result.get("missing", []), "saved": sorted(applied), "reloaded": self.reload(texts_only)}
