#!/usr/bin/env python3
"""Turn Oracle data-dictionary CSV exports into a searchable Confirm schema snapshot.

Usage:
    python3 build_snapshot.py <csv_dir> [--out <dir>] [--max-lookup-rows N]

Input files (see extract_schema.sql), all with a header row, names are case-insensitive:
    tables.csv       table_name, object_type, num_rows, comments           (required)
    columns.csv      table_name, column_id, column_name, data_type, data_length,
                     data_precision, data_scale, nullable, comments        (required)
    constraints.csv  table_name, constraint_name, constraint_type (P/U/R), position,
                     column_name, r_table_name, r_column_name              (optional)
    indexes.csv      table_name, index_name, uniqueness, column_position, column_name (optional)
    lookup_<t>.csv   any SELECT * of a lookup table                         (optional)

Output (default: ./generated next to this script):
    meta.md, index.md, relationships.md, columns_index.tsv,
    tables/<table>.md, lookups/<table>.md

Standard library only. Joins are tagged `declared` (a real foreign key) or `inferred` (all key columns of
one table appear, with the same names, in another). Inferred joins are strong hints, not proof.
"""
import argparse
import csv
import datetime
import os
import re
import sys
from collections import defaultdict

# Column names too generic to imply a join when they are a single-column key.
GENERIC = {
    "id", "name", "code", "description", "notes", "note", "comments", "comment", "flag", "type", "status",
    "date", "text", "value", "order", "seq", "sequence", "number", "no", "key", "title", "sort_order",
}
KEY_SUFFIXES = ("_code", "_key", "_no", "_number", "_num", "_id", "_ref")


def read_csv(path):
    if not os.path.exists(path):
        return None
    with open(path, newline="", encoding="utf-8-sig") as fh:
        sample = fh.read(4096)
        fh.seek(0)
        try:
            dialect = csv.Sniffer().sniff(sample, delimiters=",;\t")
        except csv.Error:
            dialect = csv.excel
        reader = csv.DictReader(fh, dialect=dialect)
        rows = []
        for raw in reader:
            rows.append({(k or "").strip().lower(): (v or "").strip() for k, v in raw.items()})
        return rows


def norm(name):
    return (name or "").strip().lower()


def safe_file(name):
    return re.sub(r"[^a-z0-9_.-]", "_", name.lower())


def md_cell(text):
    return (text or "").replace("|", "\\|").replace("\n", " ").replace("\r", " ")


def fmt_type(row):
    t = row.get("data_type", "")
    if t in ("VARCHAR2", "CHAR", "NVARCHAR2", "NCHAR", "VARCHAR", "RAW") and row.get("data_length"):
        return f"{t}({row['data_length']})"
    if t == "NUMBER" and row.get("data_precision"):
        scale = row.get("data_scale")
        return f"NUMBER({row['data_precision']},{scale})" if scale and scale != "0" else f"NUMBER({row['data_precision']})"
    return t


def load(csv_dir):
    tables_rows = read_csv(os.path.join(csv_dir, "tables.csv"))
    columns_rows = read_csv(os.path.join(csv_dir, "columns.csv"))
    if tables_rows is None or columns_rows is None:
        sys.exit("tables.csv and columns.csv are required in " + csv_dir)

    tables = {}
    for r in tables_rows:
        t = norm(r.get("table_name"))
        if t:
            tables[t] = {"type": r.get("object_type", "TABLE") or "TABLE", "rows": r.get("num_rows", ""),
                         "comment": r.get("comments", "")}

    cols = defaultdict(list)
    for r in columns_rows:
        t = norm(r.get("table_name"))
        if not t:
            continue
        tables.setdefault(t, {"type": "TABLE", "rows": "", "comment": ""})
        try:
            order = int(r.get("column_id") or 0)
        except ValueError:
            order = 0
        cols[t].append((order, r))
    for t in cols:
        cols[t].sort(key=lambda x: x[0])

    pk, uq = {}, defaultdict(dict)
    fks = defaultdict(lambda: defaultdict(list))  # fks[child][constraint] = [(pos, col, parent, parent_col)]
    cons_rows = read_csv(os.path.join(csv_dir, "constraints.csv")) or []
    pk_tmp, uq_tmp = defaultdict(list), defaultdict(lambda: defaultdict(list))
    for r in cons_rows:
        t, kind, name = norm(r.get("table_name")), (r.get("constraint_type") or "").upper(), r.get("constraint_name", "")
        try:
            pos = int(r.get("position") or 0)
        except ValueError:
            pos = 0
        col = norm(r.get("column_name"))
        if kind == "P":
            pk_tmp[t].append((pos, col))
        elif kind == "U":
            uq_tmp[t][name].append((pos, col))
        elif kind == "R":
            fks[t][name].append((pos, col, norm(r.get("r_table_name")), norm(r.get("r_column_name"))))
    for t, v in pk_tmp.items():
        pk[t] = [c for _, c in sorted(v)]
    for t, d in uq_tmp.items():
        for n, v in d.items():
            uq[t][n] = [c for _, c in sorted(v)]

    # Unique indexes as a fallback key when no primary key is declared.
    idx_rows = read_csv(os.path.join(csv_dir, "indexes.csv")) or []
    uniq_idx = defaultdict(lambda: defaultdict(list))
    for r in idx_rows:
        if (r.get("uniqueness") or "").upper() == "UNIQUE":
            try:
                pos = int(r.get("column_position") or 0)
            except ValueError:
                pos = 0
            uniq_idx[norm(r.get("table_name"))][r.get("index_name", "")].append((pos, norm(r.get("column_name"))))
    key_source = {}
    for t in tables:
        if t in pk:
            key_source[t] = "primary key"
        elif uniq_idx.get(t):
            # choose the unique index with the fewest columns
            name = min(uniq_idx[t], key=lambda n: len(uniq_idx[t][n]))
            pk[t] = [c for _, c in sorted(uniq_idx[t][name])]
            key_source[t] = f"unique index {name}"

    lookups = {}
    try:
        names = os.listdir(csv_dir)
    except OSError:
        names = []
    for fn in sorted(names):
        if fn.lower().startswith("lookup_") and fn.lower().endswith(".csv"):
            rows = read_csv(os.path.join(csv_dir, fn))
            if rows:
                lookups[fn[7:-4].lower()] = rows
    return tables, cols, pk, key_source, uq, fks, lookups


def declared_edges(fks):
    """Return {(child, parent): [(child_cols, parent_cols, constraint)]}."""
    edges = defaultdict(list)
    for child, cons in fks.items():
        for name, items in cons.items():
            items = sorted(items)
            parent = items[0][2]
            edges[(child, parent)].append(([i[1] for i in items], [i[3] for i in items], name))
    return edges


def infer_edges(tables, cols, pk, declared):
    """A table U joins to parent T when U contains every key column of T under the same name."""
    colset = {t: {norm(r["column_name"]) for _, r in cols[t]} for t in cols}
    by_col = defaultdict(set)
    for t, cs in colset.items():
        for c in cs:
            by_col[c].add(t)
    declared_pairs = {(c, p) for (c, p) in declared}
    inferred = []
    for parent, key in pk.items():
        if not key or parent not in colset:
            continue
        if len(key) == 1:
            c = key[0]
            if c in GENERIC or not (c.endswith(KEY_SUFFIXES) or "_" in c):
                continue
        candidates = set(by_col.get(key[0], set()))
        for c in key[1:]:
            candidates &= by_col.get(c, set())
        for child in sorted(candidates):
            if child == parent or (child, parent) in declared_pairs:
                continue
            strong = len(key) >= 2 or key[0].endswith(KEY_SUFFIXES)
            inferred.append((child, parent, key, "strong" if strong else "weak"))
    return inferred


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)


def join_sql(child, parent, ccols, pcols):
    cond = " AND ".join(f"{child}.{a} = {parent}.{b}" for a, b in zip(ccols, pcols))
    return f"FROM {child} JOIN {parent} ON {cond}"


def build(csv_dir, out_dir, max_lookup_rows):
    tables, cols, pk, key_source, uq, fks, lookups = load(csv_dir)
    declared = declared_edges(fks)
    inferred = infer_edges(tables, cols, pk, declared)

    out_edges = defaultdict(list)   # child -> [(parent, ccols, pcols, kind, strength)]
    in_edges = defaultdict(list)    # parent -> [(child, ccols, pcols, kind, strength)]
    for (child, parent), lst in declared.items():
        for ccols, pcols, name in lst:
            out_edges[child].append((parent, ccols, pcols, "declared", name))
            in_edges[parent].append((child, ccols, pcols, "declared", name))
    for child, parent, key, strength in inferred:
        out_edges[child].append((parent, key, key, "inferred", strength))
        in_edges[parent].append((child, key, key, "inferred", strength))

    for old in ("tables", "lookups"):
        d = os.path.join(out_dir, old)
        if os.path.isdir(d):
            for fn in os.listdir(d):
                if fn.endswith(".md"):
                    os.remove(os.path.join(d, fn))

    # ---- per-table pages
    for t in sorted(tables):
        info = tables[t]
        lines = [f"# {t}", ""]
        lines.append(f"- **Type:** {info['type'].lower()}")
        if info["rows"]:
            lines.append(f"- **Approx. rows:** {info['rows']} (from optimizer statistics; may be stale)")
        if info["comment"]:
            lines.append(f"- **Comment:** {md_cell(info['comment'])}")
        key = pk.get(t)
        lines.append(f"- **Key:** {', '.join(key) + f' ({key_source[t]})' if key else 'none declared'}")
        for name, ucols in sorted(uq.get(t, {}).items()):
            lines.append(f"- **Unique ({name}):** {', '.join(ucols)}")
        if t in lookups:
            lines.append(f"- **Lookup values:** see `../lookups/{safe_file(t)}.md`")
        lines += ["", "## Columns", "", "| # | column | type | null | key | comment |", "|---|---|---|---|---|---|"]
        for order, r in cols.get(t, []):
            c = norm(r["column_name"])
            mark = "PK" if key and c in key else ""
            fkcols = {cc for p, a, b, kind, extra in out_edges.get(t, []) for cc in a if kind == "declared"}
            if c in fkcols:
                mark = (mark + " FK").strip()
            lines.append(f"| {order} | {c} | {fmt_type(r)} | {'Y' if r.get('nullable') == 'Y' else 'N'} | {mark} | {md_cell(r.get('comments',''))} |")

        def render(edges, direction):
            rows = sorted(edges, key=lambda e: (e[3] != "declared", e[0]))
            if not rows:
                return ["(none found)"]
            out = ["| " + ("parent table" if direction == "out" else "child table") + " | on columns | kind |", "|---|---|---|"]
            for other, ccols, pcols, kind, extra in rows:
                on = ", ".join(ccols) if ccols == pcols else ", ".join(f"{a}={b}" for a, b in zip(ccols, pcols))
                tag = kind if kind == "declared" else f"inferred ({extra})"
                out.append(f"| {other} | {on} | {tag} |")
            return out

        lines += ["", "## Joins to parent tables (this table references)", ""] + render(out_edges.get(t, []), "out")
        lines += ["", "## Referenced by child tables", ""] + render(in_edges.get(t, []), "in")
        samples = [e for e in sorted(out_edges.get(t, []), key=lambda e: (e[3] != "declared", e[0]))][:3]
        if samples:
            lines += ["", "## Example joins", "", "```sql"]
            for parent, ccols, pcols, kind, extra in samples:
                lines.append(join_sql(t, parent, ccols, pcols) + f"   -- {kind}")
            lines.append("```")
        write(os.path.join(out_dir, "tables", safe_file(t) + ".md"), "\n".join(lines) + "\n")

    # ---- lookups
    for t, rows in sorted(lookups.items()):
        heads = list(rows[0].keys())
        lines = [f"# lookup values: {t}", "", f"{len(rows)} rows" + (f" (first {max_lookup_rows} shown)" if len(rows) > max_lookup_rows else ""), "",
                 "| " + " | ".join(heads) + " |", "|" + "---|" * len(heads)]
        for r in rows[:max_lookup_rows]:
            lines.append("| " + " | ".join(md_cell(r.get(h, "")) for h in heads) + " |")
        write(os.path.join(out_dir, "lookups", safe_file(t) + ".md"), "\n".join(lines) + "\n")

    # ---- index.md
    groups = defaultdict(list)
    for t in sorted(tables):
        groups[t.split("_")[0]].append(t)
    lines = ["# Confirm tables", "", f"{len(tables)} tables and views. One page per table in `tables/`; grouped by name prefix.", "",
             "| table | type | cols | key | comment |", "|---|---|---|---|---|"]
    for t in sorted(tables):
        key = ", ".join(pk.get(t, []))
        lines.append(f"| [{t}](tables/{safe_file(t)}.md) | {tables[t]['type'].lower()} | {len(cols.get(t, []))} | {key} | {md_cell(tables[t]['comment'])[:80]} |")
    lines += ["", "## Prefix groups", ""]
    for g in sorted(groups, key=lambda x: (-len(groups[x]), x)):
        if len(groups[g]) > 1:
            lines.append(f"- **{g}_*** ({len(groups[g])}): " + ", ".join(groups[g][:12]) + (" ..." if len(groups[g]) > 12 else ""))
    write(os.path.join(out_dir, "index.md"), "\n".join(lines) + "\n")

    # ---- relationships.md
    lines = ["# Relationships", "", "`child -> parent` means the child table holds the parent's key columns.", "",
             f"- Declared foreign keys: **{sum(len(v) for v in declared.values())}**", f"- Inferred joins: **{len(inferred)}**", "",
             "## Declared foreign keys", "", "| child | parent | child columns | parent columns |", "|---|---|---|---|"]
    for (child, parent), lst in sorted(declared.items()):
        for ccols, pcols, name in lst:
            lines.append(f"| {child} | {parent} | {', '.join(ccols)} | {', '.join(pcols)} |")
    lines += ["", "## Inferred joins (same key column names)", "", "| child | parent | key columns | strength |", "|---|---|---|---|"]
    for child, parent, key, strength in sorted(inferred):
        lines.append(f"| {child} | {parent} | {', '.join(key)} | {strength} |")
    write(os.path.join(out_dir, "relationships.md"), "\n".join(lines) + "\n")

    # ---- columns_index.tsv
    where = defaultdict(list)
    for t, items in cols.items():
        for _, r in items:
            where[norm(r["column_name"])].append(t)
    lines = ["column\ttable_count\ttables"]
    for c in sorted(where):
        lines.append(f"{c}\t{len(where[c])}\t{','.join(sorted(where[c]))}")
    write(os.path.join(out_dir, "columns_index.tsv"), "\n".join(lines) + "\n")

    # ---- meta.md
    with_pk = sum(1 for t in tables if pk.get(t))
    write(os.path.join(out_dir, "meta.md"), "\n".join([
        "# Snapshot metadata", "",
        f"- Built: {datetime.date.today().isoformat()}",
        f"- Tables and views: {len(tables)}",
        f"- Columns: {sum(len(v) for v in cols.values())}",
        f"- Tables with a key (declared PK or unique index): {with_pk}",
        f"- Declared foreign keys: {sum(len(v) for v in declared.values())}",
        f"- Inferred joins: {len(inferred)}",
        f"- Lookup tables with values: {len(lookups)}",
        "", "Rebuild with `python3 build_snapshot.py <csv_dir>` after a Confirm upgrade.", ""]))
    return len(tables), len(inferred), sum(len(v) for v in declared.values())


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("csv_dir")
    ap.add_argument("--out", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "generated"))
    ap.add_argument("--max-lookup-rows", type=int, default=500)
    a = ap.parse_args()
    n, inf, dec = build(a.csv_dir, a.out, a.max_lookup_rows)
    print(f"wrote {n} table pages, {dec} declared and {inf} inferred joins to {a.out}")


if __name__ == "__main__":
    main()
