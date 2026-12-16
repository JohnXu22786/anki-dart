#!/usr/bin/env python3
"""Supplement Unit 121 with Kotlin parameterized test annotations missed by Unit 96."""

import argparse
import csv
import hashlib
import io
import re
import sys
import subprocess
import tarfile
from pathlib import Path

import unit95
import unit96
import unit121

FIELDS = ("source", "line", "annotation", "method", "sha256")


def extract(source, text):
    """Return one record per active @ParameterizedTest annotation."""
    code = unit96.mask(text)
    pattern = re.compile(r"@(?:[\w.]+\.)?ParameterizedTest\b")
    # Scope the lookup to the first following declaration. An unrecognised
    # signature must never inherit the next ordinary test's name.
    boundary = re.compile(r"(?<!:)\b(?:fun|class|interface|object|val|var)\b|@(?:[\w.]+\.)?(?:Test|ParameterizedTest)\b|[{}]")
    signature = re.compile(r"fun\s+(`[^`]+`|[A-Za-z_]\w*)\s*\(")
    rows = []
    for match in pattern.finditer(code):
        line = unit96.line_at(text, match.start())
        start = boundary.search(code, match.end())
        function = signature.match(code, start.start()) if start else None
        method = text[function.start(1):function.end(1)].strip("`") if function else ""
        rows.append((source, str(line), text[match.start():match.end()], method, ""))
    return rows


def build(upstream):
    rows = []
    inventory = unit95.build(upstream).decode()
    for record in csv.DictReader(io.StringIO(inventory), delimiter="\t"):
        if record["kind"] != "test-source":
            continue
        relative = record["source"]
        path = upstream / relative
        data = path.read_bytes()
        digest = hashlib.sha256(data).hexdigest()
        if digest != record["label"]:
            raise ValueError("upstream revision mismatch: " + relative)
        for row in extract(relative, data.decode("utf-8")):
            rows.append((*row[:4], digest))
    out = io.StringIO(newline="")
    writer = csv.writer(out, delimiter="\t", lineterminator="\n")
    writer.writerow(FIELDS)
    writer.writerows(rows)
    return out.getvalue().encode()


def records(data):
    return csv.DictReader(io.StringIO(data.decode()), delimiter="\t")


def fixture_candidates(upstream, inventory):
    """Find declaration and external usage lines; lexical candidates only."""
    import collections
    declarations = collections.defaultdict(list)
    uses = collections.defaultdict(dict)
    for record in records(inventory):
        if record["kind"] != "test-source":
            continue
        source = record["source"]
        code = unit96.mask((upstream / source).read_text(encoding="utf-8"))
        for n, line in enumerate(code.splitlines(), 1):
            if line.strip().startswith(("import ", "package ")):
                continue
            for name in re.findall(r"\b(?:class|interface|object|fun)\s+(\w+)", line):
                declarations[source].append((name, n))
            for name in re.findall(r"\b[A-Za-z_]\w{4,}\b", line):
                uses[name].setdefault(source, n)
    result = {}
    for source, names in declarations.items():
        first = names[0]
        result[source] = f"{source}:{first[1]} ({first[0]})"
        for name, line in names:
            caller = next(((p, i) for p, i in uses[name].items() if p != source), None)
            if caller:
                result[source] = f"{source}:{line} ({name}); possible use {caller[0]}:{caller[1]}"
                break
    return result


ROOT = Path(__file__).resolve().parent.parent


def resolve_revision(ref):
    def resolve(value):
        return subprocess.check_output(
            ["git", "rev-parse", "--verify", "--end-of-options", value + "^{commit}"],
            cwd=ROOT, text=True,
        ).strip()

    revision = resolve(ref)
    # Unit 121 checks paths against the local app. Require the same base.
    if revision != resolve("HEAD"):
        raise ValueError("check out the requested revision before reconciling")
    return revision


def dart_references(revision):
    """Index citations from the named commit, ignoring local edits."""
    from collections import defaultdict
    citations = defaultdict(set)
    tests = defaultdict(set)
    data = subprocess.check_output(
        ["git", "archive", revision, "lib", "test", "apps/anki/lib", "apps/anki/test"],
        cwd=ROOT,
    )
    with tarfile.open(fileobj=io.BytesIO(data)) as archive:
        for path in archive:
            if not path.isfile() or not path.name.endswith(".dart"):
                continue
            text = archive.extractfile(path).read().decode()
            relative = path.name
            for filename in re.findall(r"\b(\w+\.kt)\b", text[:2500]):
                citations[filename].add(relative)
            if path.name.endswith("_test.dart"):
                for match in re.finditer(r"""\btest(?:Widgets)?\(\s*['"]([^'"\n]+)['"]""", text):
                    tests[match[1]].add(f"{relative}:{unit96.line_at(text, match.start())}")
    return citations, tests


def same_sources(item, revision):
    """Compare the two cited blobs. A shallow checkout can lack the old commit."""
    def blob(ref, path):
        if not re.fullmatch(r"[0-9a-f]{7,64}", ref):
            return None
        result = subprocess.run(
            ["git", "rev-parse", "--verify", "--quiet", f"{ref}:{path}"],
            cwd=Path(__file__).resolve().parent.parent, capture_output=True,
        )
        return result.stdout.strip() if result.returncode == 0 else None

    for field in ("implementation", "test"):
        path = item[field].split(":")[0]
        expected = blob(item["evidence_revision"], path)
        if not expected or expected != blob(revision, path):
            return False
    return True


def reconcile(ledger, inventory, annotations, revision, reviews=(), fixtures=None, plans=(), references=None):
    """Preserve original IDs and keep supplementary test methods independent."""
    leads = {r["source"]: r for r in records(inventory) if r["kind"] == "test-source"}
    plans = {r["row_id"]: r for r in plans}
    citations, named = references or ({}, {})
    checked = {}
    for item in reviews:
        key = item["row_id"]
        if key in checked or item["status"] not in {"partial", "restricted", "verified-unit"}:
            raise ValueError("duplicate or invalid review: " + key)
        if not all(item[field] for field in ("implementation", "test", "evidence_revision", "reproduce", "next_action")):
            raise ValueError("missing review evidence: " + key)
        if item["status"] == "verified-unit" and not all(
            item.get(field, "").strip() for field in ("setup", "action", "assertions")
        ):
            raise ValueError("missing verified case details: " + key)
        checked[key] = {k: v for k, v in item.items() if v}
    out = io.StringIO(newline="")
    writer = csv.writer(out, delimiter="\t", lineterminator="\n")
    fields = ("row_id", "revision", "locator", "file_citation_candidates", "same_title_candidates", "source", "method", "setup", "action",
              "assertions", "module_lead", "test_lead", "owner", "implementation",
              "test", "evidence_revision", "status", "reproduce", "blocker", "next_action")
    writer.writerow(fields)
    unresolved = 0
    cases = [r for r in records(ledger) if r["method"]]
    for annotation in records(annotations):
        source = annotation["source"]
        locator = source + ":" + annotation["line"]
        cases.append(dict(source=source, locator=locator, row_id="parameterized:" + locator,
                          method=annotation["method"] or "<unresolved>", owner="135",
                          next_action="Inspect parameter provider and compare every case at " + locator))
    for row in cases:
        source = row["source"]
        lead = leads[source]
        locator = row.get("locator", source)
        row.update(revision=revision, status="unverified", module_lead=lead["module_lead"],
                   test_lead=lead["module_test_lead"], reproduce="Inspect " + locator)
        if row["method"].startswith("<file-level:"):
            row["blocker"] = "No ordinary test parsed in " + source
            fixture = (fixtures or {}).get(source, source + ":1")
            row["reproduce"] = f"Open {fixture}; run the consuming test with this fixture"
            plan = plans.pop(row["row_id"], None)
            if plan:
                if plan["source"] != source or plan["sha256"] != lead["label"]:
                    raise ValueError("stale fixture plan: " + source)
                row.update(plan)
            row["next_action"] = f"Check inheritance and caller assertions at {fixture}"
        elif lead["module_test_lead"] == "-":
            row["blocker"] = "No Dart test lead for " + locator
        else:
            row["blocker"] = f'{lead["module_test_lead"]} has no verified assertion for {locator}'
        if not row["method"].startswith("<file-level:"):
            row["reproduce"] = f'Run {locator}; {row.get("action", "")}; compare {row.get("assertions", "")}'
        evidence = checked.pop(row["row_id"], {})
        if evidence and evidence.get("sha256") != lead.get("label"):
            raise ValueError("stale review: " + row["row_id"])
        row.update(evidence)
        row["locator"] = locator
        cited = sorted(citations.get(Path(source).name, ()))
        matches = sorted(named.get(row["method"], ()))
        row.update(file_citation_candidates="; ".join(cited),
                   same_title_candidates="; ".join(matches))
        if evidence and not same_sources(evidence, revision):
            row.update(status="unverified", blocker="Changed or unavailable Dart evidence at " + revision,
                       next_action="Re-run " + evidence["test"] + " for " + locator)
        if not evidence and row["row_id"].startswith("parameterized:"):
            row["blocker"] = "Provider values and expectations not extracted at " + locator
            row["reproduce"] = row["next_action"]
        elif not evidence and not row["method"].startswith("<file-level:"):
            row["blocker"] += (
                f"; explicit file citations: {len(cited)}; exact test titles: {len(matches)}"
            )
            row["next_action"] = (
                f"Trace {locator} against {(matches or cited or ['the shared Dart sources'])[0]}; "
                f"inspect helpers and confirm {row.get('assertions') or 'the expected result'}"
            )
        writer.writerow([row.get(field, "") for field in fields])
        unresolved += row["status"] != "verified-unit"
    if plans:
        raise ValueError("unmatched fixture plans")
    if checked:
        raise ValueError("unmatched review IDs: " + ", ".join(sorted(checked)))
    return out.getvalue().encode(), unresolved


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--upstream", type=Path, required=True)
    parser.add_argument("--reconcile", metavar="REVISION",
                        help="emit all Unit 121 test leads with candidate links at this revision")
    args = parser.parse_args()
    try:
        payload = build(args.upstream)
        summary = f"{payload.count(bytes([10])) - 1} supplementary annotations"
        if args.reconcile:
            revision = resolve_revision(args.reconcile)
            inventory = unit95.build(args.upstream)
            payload, unresolved = reconcile(
                unit121.build(args.upstream), inventory, payload, revision,
                records(Path(__file__).with_name("unit135_reviews.tsv").read_bytes()),
                fixture_candidates(args.upstream, inventory),
                records(Path(__file__).with_name("unit135_fixtures.tsv").read_bytes()),
                dart_references(revision),
            )
            summary = f"{unresolved} test leads awaiting semantic verification"
    except (OSError, ValueError, KeyError, subprocess.CalledProcessError) as exc:
        print(f"unit135: unable to build supplementary annotations: {exc}", file=sys.stderr)
        raise SystemExit(2)
    sys.stdout.buffer.write(payload)
    print(summary, file=sys.stderr)


if __name__ == "__main__":
    main()
