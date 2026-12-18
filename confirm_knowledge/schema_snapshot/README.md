# Confirm schema snapshot

The Confirm manuals show about 60 tables in diagrams. Confirm has hundreds. This folder is how the agent gets **every** table,
column, key and join from **your** database, so it can write SQL without guessing.

## Build it (about 10 minutes, one time, repeat after a Confirm upgrade)

1. Open `extract_schema.sql` in SQL Developer or Toad, connected as the Confirm schema user (or any user who can see the tables).
2. Run statements 1 to 4 and export each result to CSV, keeping the header row:
   `tables.csv`, `columns.csv`, `constraints.csv`, `indexes.csv`.
   Optional but valuable: run the lookup statements L1 to L14 and export each as `lookup_<table>.csv`
   (for example `lookup_feature_group.csv`). They give the real codes (which asset codes are feature groups, job status flags, and so on).
   Drop any statement that fails: the table may not exist in your version.
3. Put the CSVs in one folder and run:
   ```
   python3 build_snapshot.py /path/to/csv_folder
   ```
   This writes `generated/` (table pages, `index.md`, `relationships.md`, `columns_index.tsv`, `lookups/`). Commit `generated/`.

Or skip steps 1 to 3: export the CSVs, attach them to a chat with the Confirm agent and ask it to "build the schema snapshot".

## What the agent does with it

- `generated/tables/<table>.md`: columns, key, joins to parents and children, example join SQL.
- `generated/relationships.md`: every declared foreign key and every inferred join. **declared** = a real foreign key.
  **inferred** = another table carries all of this table's key columns under the same names: a strong hint, not proof.
- `generated/columns_index.tsv`: which tables hold a column (answers "where is `officer_code`?").
- `generated/lookups/`: real code and name lists.

## Privacy

Only structure and lookup code/name lists. Do not export tables that hold people (users, officers, enquiries, customers).

## Tests

`python3 -m unittest schema_snapshot/tests/test_build.py` (from `confirm_knowledge/`) checks the builder on an invented mini schema.
The test data is **not** Confirm's schema and never goes into `generated/`.
