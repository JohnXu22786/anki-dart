#!/usr/bin/env python3
"""Export upstream Kotlin test intent as traceable setup/action/assertion rows."""

import argparse, csv, hashlib, io, re, sys
from pathlib import Path
import unit95

FIELDS = (
    "source",
    "sha256",
    "test",
    "owner",
    "setup",
    "action",
    "assertions",
    "limitations",
    "line",
    "review_context",
)
OWNER_HINTS = {
    "import": "113",
    "export": "113",
    "backup": "100",
    "syncworker": "101",
    "syncmedia": "101",
    "loginsync": "101",
    "sync": "101",
    "profile": "98",
    "migration": "98",
    "restore": "98",
    "flashcardviewer": "105",
    "tts": "111",
    "sound": "111",
    "tags": "108",
    "setduedate": "108",
    "fieldfilter": "110",
    "insertfield": "109",
    "clipboard": "109",
    "fileutil": "113",
    "locale": "118",
    "theme": "118",
    "accessibility": "118",
    "font": "118",
    "search": "107",
    "rollover": "97",
    "recovery": "98",
    "reminder": "115",
    "reviewer": "105",
    "fsrs": "97",
    "occlusion": "112",
    "template": "110",
    "mediacheck": "99",
    "notetype": "109",
    "settings": "103",
    "filtereddeck": "104",
    "study": "104",
    "deck": "104",
    "browser": "107",
    "cardbrowser": "107",
    "editor": "109",
    "note": "109",
    "media": "111",
    "audio": "111",
    "video": "111",
    "database": "108",
    "scheduler": "97",
    "schedule": "97",
    "statistics": "114",
    "notification": "115",
    "permission": "116",
    "crash": "117",
    "preference": "103",
    "setting": "103",
    "web": "102",
    "preview": "106",
    "whiteboard": "106",
}


def owner(path, method=""):
    if (
        "analytics" in Path(path).stem.lower()
        or "/logging/" in path
        or "/analytics/" in path
    ):
        return "117"
    if Path(path).stem.lower() in {"cardtest", "collectiontest"}:
        return "97"
    if Path(path).stem == "BrowserColumnCollectionTest":
        return "107"
    # Specific operations on screens hosting multiple features.
    if Path(path).stem in {"DeckPickerTest", "ReviewerTest", "CardBrowserTest"}:
        for key in ("import", "export", "backup", "whiteboard", "preview", "sync"):
            if (
                re.search(r"(?<![a-z])" + key, method.lower())
                or key.capitalize() in method
            ):
                return OWNER_HINTS[key]

    # Match starts of Kotlin name components, then nearest package.
    for part in reversed(Path(path).with_suffix("").parts):
        words = re.sub(r"(?<=[a-z0-9])(?=[A-Z])", " ", part).lower().split()
        suffixes = ["".join(words[i:]) for i in range(len(words))]
        for key, unit in OWNER_HINTS.items():
            if any(word.startswith(key) for word in suffixes):
                return unit
    return "116"


def mask(src):
    """Replace comments and string contents with spaces while preserving offsets/lines."""
    out = list(src)
    i = 0
    n = len(src)
    while i < n:
        if src.startswith("//", i):
            j = src.find("\n", i)
            j = n if j < 0 else j
            for k in range(i, j):
                out[k] = " "
            i = j
        elif src.startswith("/*", i):
            depth = 1
            j = i + 2
            while j < n and depth:
                if src.startswith("/*", j):
                    depth += 1
                    j += 2
                elif src.startswith("*/", j):
                    depth -= 1
                    j += 2
                else:
                    j += 1
            for k in range(i, j):
                if out[k] != "\n":
                    out[k] = " "
            i = j
        elif src[i] == "`":
            j = src.find("`", i + 1)
            if j < 0:
                i += 1
                continue
            for k in range(i + 1, j):
                out[k] = "_"
            i = j + 1
        elif src[i] in ('"', "'"):
            q = src[i]
            triple = src.startswith(q * 3, i)
            end = q * 3 if triple else q
            j = i + len(end)
            while j < n:
                if not triple and src[j] == "\\":
                    j = min(n, j + 2)
                    continue
                if src.startswith(end, j):
                    j += len(end)
                    while triple and j < n and src[j] == q:
                        j += 1
                    break
                j += 1
            for k in range(i, j):
                if out[k] != "\n":
                    out[k] = " "
            i = j
        else:
            i += 1
    return "".join(out)


def line_at(src, pos):
    return src.count("\n", 0, pos) + 1


def extract(path, src, digest):
    code = mask(src)
    rows = []
    test_annotation = re.compile(r"@(?:[\w.]+\.)?Test\b")
    ignored = re.compile(r"@(?:[\w.]+\.)?(?:Ignore|Disabled)\b")
    hooks = []
    seen = set()
    matches = list(
        re.finditer(
            r"(?:(?:@[A-Za-z_][\w.]*(?:\([^)]*\))?)[\s\r\n]*)+(?:(?:public|internal|override|suspend|open|final|private|protected)\s+)*fun\s+(`[^`]+`|[A-Za-z_]\w*)\s*\([^)]*\)[^{=]*([{=])",
            code,
        )
    )
    for m in matches:
        if re.search(r"@(?:[\w.]+\.)?(?:Before|BeforeEach|BeforeClass)\b", m.group()):
            hooks.append(f"L{line_at(src,m.start(1))}: {src[m.start(1):m.end(1)]}")
    for m in matches:
        test = test_annotation.search(m.group())
        if not test:
            continue
        pos = m.start() + test.start()
        seen.add(pos)
        name = src[m.start(1) : m.end(1)].strip("`")
        start = m.end()
        depth = 1
        j = start
        base = line_at(src, start)
        if m.group(2) == "=":
            stack = []
            while j < len(code):
                ch = code[j]
                if ch in "({[":
                    stack.append(ch)
                elif ch in ")}]":
                    if not stack:
                        break
                    stack.pop()
                elif ch in "\n;" and not stack and code[start:j].strip():
                    break
                j += 1
            body = src[start:j]
            masked = code[start:j]
            expr_gap = True
        else:
            while j < len(code) and depth:
                if code[j] == "{":
                    depth += 1
                elif code[j] == "}":
                    depth -= 1
                j += 1
            body = src[start : j - 1]
            masked = code[start : j - 1]
            expr_gap = False
        raw_lines = body.split("\n")
        clean_lines = masked.split("\n")

        def refs(pred):
            matches = []
            for idx, clean in enumerate(clean_lines):
                if not pred(raw_lines[idx], clean):
                    continue
                end = idx
                balance = clean.count("(") - clean.count(")")
                while balance > 0 and end + 1 < len(clean_lines):
                    end += 1
                    balance += clean_lines[end].count("(") - clean_lines[end].count(")")
                text = " ".join(part.strip() for part in raw_lines[idx : end + 1])
                matches.append(f"L{base+idx}: {text}")
            return "; ".join(matches) or "UNPARSED: no matching evidence"

        setup = refs(
            lambda r, c: bool(
                re.search(
                    r"\b(before|setup|fixture|mock|inject|prepare|create|insert|launch|start|open|build|withActivity|activityScenario|runTest)(?:[A-Z]\w*)?\b",
                    c,
                    0,
                )
            )
        )
        assertions = refs(
            lambda r, c: bool(
                re.search(
                    r"\b(assert[A-Z]\w*|assertThat|assertEquals|assertTrue|assertFalse|assertNull|assertNotNull|assertThrows|verify|expect|should[A-Z]\w*|isEqualTo)\b",
                    c,
                )
            )
        )
        action = refs(
            lambda r, c: bool(
                re.search(
                    r"\b(click\w*|tap\w*|press\w*|perform|dispatch|submit|save|delete|update|select|grade|answer|type|swipe|navigate|call|invoke|execute|trigger)(?:[A-Z]\w*)?\b",
                    c,
                    0,
                )
            )
        )
        flags = [f"body L{base}–L{line_at(src, j)}; lexical leads only"]
        if expr_gap:
            flags.append("expression body; verify continuation and helper calls")
        if "UNPARSED" in setup or "UNPARSED" in action or "UNPARSED" in assertions:
            flags.append("lexical extraction gap; inspect source")
        if hooks:
            setup = "file setup candidates: " + "; ".join(hooks) + "; " + setup
        if ignored.search(code):
            flags.append("file contains ignored/disabled annotation; verify scope")
        rows.append(
            (
                path,
                digest,
                name,
                owner(path, name),
                setup,
                action,
                assertions,
                "; ".join(flags) or "lexical leads only; parity not established",
                line_at(src, pos),
                (
                    " | ".join(
                        f"L{base+i}: {raw.strip()}"
                        for i, raw in enumerate(raw_lines)
                        if clean_lines[i].strip()
                    )
                    if "lexical extraction gap; inspect source" in flags
                    else "-"
                ),
            )
        )
    for t in test_annotation.finditer(code):
        if t.start() not in seen:
            rows.append(
                (
                    path,
                    digest,
                    "<unparsed annotation>",
                    owner(path),
                    "UNPARSED",
                    "UNPARSED",
                    "UNPARSED",
                    "manual review required",
                    line_at(src, t.start()),
                    "Inspect annotation and following declaration",
                )
            )
    if not rows:
        rows.append(
            (
                path,
                digest,
                "<file-level: no test method parsed>",
                owner(path),
                "UNPARSED: inspect inherited setup/helpers",
                "UNPARSED: inspect call sites",
                "UNPARSED: inspect assertions",
                "helper or unsupported test structure; manual review required",
                1,
                "Inspect file for helpers and inherited tests",
            )
        )
    return rows


ALARM = "AnkiDroid/src/test/java/com/ichi2/widget/DayRolloverAlarmTest.kt"
REVIEWED = {
    (ALARM, 37, "doScheduleNext calls setWindow with dayCutoff"): (
        "97",
        "L24–29 mock alarm manager, L40 day cutoff in ms",
        "L42 scheduleNextInternal",
        "L44–53 RTC_WAKEUP window at future cutoff",
    ),
    (ALARM, 56, "doScheduleNext does not crash"): (
        "97",
        "L59–61 setWindow throws SecurityException",
        "L63 scheduleNextInternal",
        "L63 no exception escapes",
    ),
    (
        "AnkiDroid/src/test/java/com/ichi2/anki/scheduling/FsrsTest.kt",
        11,
        "FSRS version is mapped to user-facing version",
    ): (
        "97",
        "L13 configured FSRS library version",
        "L13 read Fsrs.displayVersion",
        "L13 display version is non-null",
    ),
}


def build(upstream):
    raw = unit95.build(upstream)
    loc = list(csv.DictReader(io.StringIO(raw.decode()), delimiter="\t"))
    root = Path(upstream)
    rows = []
    pending = REVIEWED.copy()
    for rec in loc:
        if rec["kind"] != "test-source":
            continue
        p = root / rec["source"]
        data = p.read_bytes()
        digest = hashlib.sha256(data).hexdigest()
        if digest != rec["label"]:
            raise ValueError("upstream revision mismatch: " + rec["source"])
        for evidence in extract(rec["source"], data.decode(), digest):
            verified = pending.pop((evidence[0], evidence[8], evidence[2]), None)
            if verified:
                evidence = (
                    *evidence[:3],
                    *verified,
                    "reviewed upstream intent only",
                    *evidence[8:],
                )
            rows.append((*evidence, rec["kind"], rec["occurrence"], rec["identifier"]))
    if pending:
        raise ValueError(f"stale test references: {list(pending)}")
    out = io.StringIO(newline="")
    w = csv.writer(out, delimiter="\t", lineterminator="\n")
    w.writerow((*FIELDS, "kind", "occurrence", "identifier"))
    w.writerows(rows)
    return out.getvalue().encode()


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--upstream", type=Path, required=True)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--require-reviewed", action="store_true")
    a = ap.parse_args()
    data = build(a.upstream)
    if a.check or a.require_reviewed:
        r = list(csv.DictReader(io.StringIO(data.decode()), delimiter="\t"))
        methods = [
            x
            for x in r
            if x["test"]
            not in {"<file-level: no test method parsed>", "<unparsed annotation>"}
        ]
        unresolved = sum(
            any("UNPARSED" in x[k] for k in ("setup", "action", "assertions"))
            for x in methods
        )
        print(
            f"{len(methods)} method leads, {unresolved} with extraction gaps, "
            f"{sum(x['test'].startswith('<file-level:') for x in r)} file-only rows, "
            f"{sum(x['test']=='<unparsed annotation>' for x in r)} unmatched annotations"
        )
        print(
            f'{len(r)} evidence rows from {len(set(x["source"] for x in r))} source files; all source hashes validated'
        )
        remaining = sum(x["limitations"] != "reviewed upstream intent only" for x in r)
        print(f"{remaining} evidence rows require source review")
        if a.require_reviewed and remaining:
            raise SystemExit(1)
    else:
        sys.stdout.buffer.write(data)


if __name__ == "__main__":
    main()
