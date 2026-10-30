"""Tests for the Data Desk's file handling and its schema. Run by `python tools/gd.py test`."""

import shutil
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(HERE))

import desk_core  # noqa: E402
from desk_core import BOM, BadEdit, Conflict, CsvFile, Desk  # noqa: E402

GOOD = {"ok": True, "errors": [], "missing": []}


class CsvFileTest(unittest.TestCase):
    def test_every_real_file_round_trips_exactly(self):
        for rel in desk_core.schema_files(desk_core.load_schema()):
            text = desk_core.read_text(ROOT / rel)
            self.assertEqual(CsvFile(text).text(), text, rel)

    def test_an_edit_changes_only_its_record(self):
        text = BOM + 'id,text,note\r\na,"keeps, its quotes",\r\nb,"unneeded quotes",x\r\n'
        f = CsvFile(text)
        self.assertTrue(f.set_cell(0, "note", "new"))
        self.assertEqual(f.text(), BOM + 'id,text,note\r\na,"keeps, its quotes",new\r\nb,"unneeded quotes",x\r\n')

    def test_the_same_value_changes_nothing(self):
        text = 'id,text\na,"quoted"\n'
        f = CsvFile(text)
        self.assertFalse(f.set_cell(0, "text", "quoted"))
        self.assertEqual(f.text(), text)

    def test_values_needing_quotes_and_lines(self):
        f = CsvFile("id,text,note\na,b\n\nc,\"two\nlines\",n\n")
        f.set_cell(0, "note", 'has, "both"')
        self.assertEqual(f.text(), 'id,text,note\na,b,"has, ""both"""\n\nc,"two\nlines",n\n')
        self.assertEqual(f.cell(2, "text"), "two\nlines")
        self.assertEqual([row for row, _ in f.data_rows()], [0, 2])

    def test_no_last_line_ending_stays_that_way(self):
        f = CsvFile("id,v\na,1")
        f.set_cell(0, "v", "2")
        self.assertEqual(f.text(), "id,v\na,2")


class DeskTest(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.root = Path(self.dir.name)
        schema = desk_core.load_schema()
        for rel in desk_core.schema_files(schema):
            (self.root / rel).parent.mkdir(exist_ok=True)
            shutil.copy(ROOT / rel, self.root / rel)
        self.check_result = GOOD
        self.reloads = []
        self.desk = Desk(self.root, lambda: self.check_result, self._reload)

    def tearDown(self):
        self.dir.cleanup()

    def _reload(self, texts_only):
        self.reloads.append(texts_only)
        return "texts" if texts_only else "data"

    def _edit(self):
        data = self.desk.snapshot()["files"]["locale/ui.csv"]
        row = data["rows"][0]
        return row, [{"file": "locale/ui.csv", "row": row["row"], "column": "en", "value": "Changed"}], {"locale/ui.csv": data["hash"]}

    def _read(self, rel="locale/ui.csv"):
        return desk_core.read_text(self.root / rel)

    def test_preview_writes_nothing(self):
        row, edits, hashes = self._edit()
        before = self._read()
        changes = self.desk.preview(edits, hashes)
        self.assertEqual(changes, [{"file": "locale/ui.csv", "key": row["cells"]["key"], "column": "en", "old": row["cells"]["en"], "new": "Changed"}])
        self.assertEqual(self._read(), before)

    def test_save_writes_and_shows_it_in_the_game(self):
        row, edits, hashes = self._edit()
        result = self.desk.save(edits, hashes)
        self.assertTrue(result["ok"])
        self.assertEqual(result["saved"], ["locale/ui.csv"])
        self.assertEqual(result["reloaded"], "texts")
        self.assertIn("Changed", self._read())

    def test_saving_data_reloads_all_of_it(self):
        data = self.desk.snapshot()["files"]["data/origins.csv"]
        edits = [{"file": "data/origins.csv", "row": 0, "column": "note", "value": "x"}]
        self.assertEqual(self.desk.save(edits, {"data/origins.csv": data["hash"]})["reloaded"], "data")
        self.assertEqual(self.reloads, [False])

    def test_a_failed_check_puts_every_file_back(self):
        _row, edits, hashes = self._edit()
        before = self._read()
        self.check_result = {"ok": False, "errors": ["bad"], "missing": []}
        result = self.desk.save(edits, hashes)
        self.assertEqual((result["ok"], result["errors"], result["saved"]), (False, ["bad"], []))
        self.assertEqual(self._read(), before)
        self.assertEqual(self.reloads, [])

    def test_a_check_that_cannot_run_puts_it_back_too(self):
        def broken():
            raise RuntimeError("no godot")
        self.desk.check = broken
        _row, edits, hashes = self._edit()
        before = self._read()
        self.assertFalse(self.desk.save(edits, hashes)["ok"])
        self.assertEqual(self._read(), before)

    def test_a_file_changed_elsewhere_is_not_overwritten(self):
        _row, edits, hashes = self._edit()
        outside = self._read() + "a.b,c,d,\n"
        desk_core.write_text(self.root / "locale/ui.csv", outside)
        with self.assertRaises(Conflict):
            self.desk.save(edits, hashes)
        self.assertEqual(self._read(), outside)

    def test_only_known_files_and_cells(self):
        _row, _edits, hashes = self._edit()
        for bad in [
            {"file": "project.godot", "row": 0, "column": "x", "value": "y"},
            {"file": "locale/ui.csv", "row": 9999, "column": "en", "value": "y"},
            {"file": "locale/ui.csv", "row": 0, "column": "nope", "value": "y"},
            {"file": "locale/ui.csv", "row": 0, "column": "en", "value": 3},
        ]:
            with self.assertRaises(BadEdit, msg=str(bad)):
                self.desk.preview([bad], hashes)

    def test_nothing_changed_saves_nothing(self):
        row, edits, hashes = self._edit()
        edits[0]["value"] = row["cells"]["en"]
        self.assertEqual(self.desk.save(edits, hashes)["saved"], [])
        self.assertEqual(self.reloads, [])


class SchemaTest(unittest.TestCase):
    """The schema must match the real files, so a new table or column can't be forgotten."""

    @classmethod
    def setUpClass(cls):
        cls.schema = desk_core.load_schema()
        cls.tables = {}
        for name, table in cls.schema["tables"].items():
            f = CsvFile(desk_core.read_text(ROOT / table["file"]))
            cls.tables[name] = (table, f, [r["cells"] for _, r in f.data_rows()])
        cls.keys = set()
        for rel in cls.schema["locale"]:
            f = CsvFile(desk_core.read_text(ROOT / rel))
            cls.keys |= {r["cells"][0] for _, r in f.data_rows()}

    def _column(self, name, column):
        _table, f, rows = self.tables[name]
        i = f.header.index(column)
        return [r[i] if i < len(r) else "" for r in rows]

    def _ids(self, name):
        table = self.tables[name][0]
        parts = [self._column(name, k) for k in table["key"]]
        return {".".join(p) for p in zip(*parts)}

    def test_every_csv_is_covered(self):
        known = set(desk_core.schema_files(self.schema))
        for folder in ["data", "locale"]:
            for path in (ROOT / folder).glob("*.csv"):
                self.assertIn(f"{folder}/{path.name}", known, "add it to tools/data_desk/schema.json")

    def test_every_column_is_covered(self):
        for name, (table, f, _rows) in self.tables.items():
            for column in f.header:
                self.assertTrue(column == "note" or column in table["key"] or column in table["columns"], f"{name}.{column} is not in tools/data_desk/schema.json")
            for column in table["columns"]:
                self.assertIn(column, f.header, f"{name}.{column}")

    def test_references_point_at_real_rows(self):
        for name, (table, _f, _rows) in self.tables.items():
            for column, info in table["columns"].items():
                values = self._column(name, column)
                if "ref" in info:
                    for v in values:
                        if v or not info.get("optional"):
                            self.assertIn(v, self._ids(info["ref"]), f"{name}.{column}")
                if "ref_list" in info:
                    docs = set(self._column("documents", info["ref_list"]))
                    for v in values:
                        self.assertLessEqual(set(v.split()), docs, f"{name}.{column}")
                if "enum" in info:
                    self.assertLessEqual(set(values), set(info["enum"]), f"{name}.{column}")

    def test_extras_and_texts_exist(self):
        for name, (table, _f, _rows) in self.tables.items():
            for extra in table.get("extras", []):
                self.assertIn(extra["column"], self.tables[extra["table"]][1].header)
            for text in table.get("texts", []):
                for v in self._column(name, text["column"]):
                    self.assertIn(text["prefix"] + v, self.keys, f"{name}")


if __name__ == "__main__":
    unittest.main()
