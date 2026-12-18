"""Self-test for build_snapshot.py using a SYNTHETIC mini schema.

The feature/feature_type/feat_measurement tables follow 01_schema_reference.md; the gang tables are INVENTED
only to exercise the builder. This data is never written to generated/ and is not Confirm's real schema.
Run:  python3 -m unittest schema_snapshot/tests/test_build.py   (from confirm_knowledge/)
"""
import csv, os, sys, tempfile, unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import build_snapshot as b  # noqa: E402

TABLES = {  # name: (columns, pk)
    "feature_group": (["feature_group_code", "feature_group_name"], ["feature_group_code"]),
    "feature_type": (["feature_type_code", "feature_type_name", "feature_group_code"], ["feature_type_code"]),
    "feature": (["site_code", "plot_number", "feature_type_code", "feature_deadflag", "notes"], ["site_code", "plot_number"]),
    "feat_measurement": (["site_code", "plot_number", "measurement_code", "feature_quantity"], ["site_code", "plot_number", "measurement_code"]),
    "measurement_type": (["measurement_code", "measurement_name"], ["measurement_code"]),
    "gang": (["gang_code", "gang_name"], ["gang_code"]),
    "gang_job": (["job_number", "gang_code", "item_number"], ["job_number", "item_number"]),
    "lonely": (["notes", "name"], []),
}


def w(path, header, rows):
    with open(path, "w", newline="") as fh:
        wr = csv.writer(fh)
        wr.writerow(header)
        wr.writerows(rows)


class BuildTest(unittest.TestCase):
    def setUp(self):
        self.src, self.out = tempfile.mkdtemp(), tempfile.mkdtemp()
        w(f"{self.src}/tables.csv", ["TABLE_NAME", "OBJECT_TYPE", "NUM_ROWS", "COMMENTS"], [[t.upper(), "TABLE", "10", ""] for t in TABLES])
        w(f"{self.src}/columns.csv", ["TABLE_NAME", "COLUMN_ID", "COLUMN_NAME", "DATA_TYPE", "DATA_LENGTH", "DATA_PRECISION", "DATA_SCALE", "NULLABLE", "COMMENTS"],
          [[t.upper(), i + 1, c.upper(), "VARCHAR2", 20, "", "", "N", ""] for t, (cs, _) in TABLES.items() for i, c in enumerate(cs)])
        cons = []
        for t, (_, pk) in TABLES.items():
            cons += [[t.upper(), f"PK_{t}", "P", i + 1, c.upper(), "", ""] for i, c in enumerate(pk)]
        cons.append(["FEATURE_TYPE", "FK_FT_FG", "R", 1, "FEATURE_GROUP_CODE", "FEATURE_GROUP", "FEATURE_GROUP_CODE"])
        w(f"{self.src}/constraints.csv", ["TABLE_NAME", "CONSTRAINT_NAME", "CONSTRAINT_TYPE", "POSITION", "COLUMN_NAME", "R_TABLE_NAME", "R_COLUMN_NAME"], cons)
        w(f"{self.src}/lookup_feature_group.csv", ["FEATURE_GROUP_CODE", "FEATURE_GROUP_NAME"], [["AA", "Arboricultural Asset"], ["DAGA", "Drainage Gully"]])
        self.result = b.build(self.src, self.out, 500)

    def read(self, rel):
        with open(os.path.join(self.out, rel)) as fh:
            return fh.read()

    def test_files(self):
        for rel in ("meta.md", "index.md", "relationships.md", "columns_index.tsv", "tables/feature.md", "lookups/feature_group.md"):
            self.assertTrue(os.path.exists(os.path.join(self.out, rel)), rel)

    def test_declared_fk(self):
        rel = self.read("relationships.md")
        self.assertIn("| feature_type | feature_group | feature_group_code | feature_group_code |", rel)

    def test_composite_key_inferred(self):
        page = self.read("tables/feat_measurement.md")
        self.assertIn("| feature | site_code, plot_number | inferred (strong) |", page)
        self.assertIn("FROM feat_measurement JOIN feature ON feat_measurement.site_code = feature.site_code AND feat_measurement.plot_number = feature.plot_number", page)

    def test_single_key_inferred_and_reverse(self):
        self.assertIn("| measurement_type | measurement_code | inferred (strong) |", self.read("tables/feat_measurement.md"))
        self.assertIn("| feat_measurement |", self.read("tables/measurement_type.md"))
        self.assertIn("| gang | gang_code | inferred (strong) |", self.read("tables/gang_job.md"))

    def test_no_false_edges(self):
        self.assertNotIn("lonely", self.read("relationships.md"))   # generic 'name'/'notes' never imply joins
        self.assertNotIn("| feature_type | feature_group_code | inferred", self.read("relationships.md"))  # declared, not re-inferred

    def test_lookup_and_columns_index(self):
        self.assertIn("Arboricultural Asset", self.read("lookups/feature_group.md"))
        self.assertIn("site_code\t2\tfeat_measurement,feature", self.read("columns_index.tsv"))


if __name__ == "__main__":
    unittest.main()
