# V9 migration baseline

At anki-dart 0df06479 the Unit 48 source inventory reproduces against
AnkiDroid 2.25.3 (d9bf072f814a0c37d30a694192593b31ff2df875).
All 833 source and 562 test hashes match. The scheduling reference is
Anki Core e64c6b1aee3e8d668fb8bbe084beada8e070d985.

Run from the repository root with the pinned Android source.

    python3 tool/audit_ankidroid.py --upstream /path/to/Anki-Android --check
    python3 tool/unit64.py --check
    python3 tool/unit72.py --check
    python3 tool/unit72.py > /tmp/unit72.tsv
    python3 tool/unit72.py --delta > /tmp/unit72-delta.tsv

The first export retains all 3,242 locators including dynamic actions,
background entries, keyless containers and tests. The 554 specialized records
expand to 567 locations by pairing repeated preference paths and occurrences.
The 39 previously unmapped records now have explicit module assignments
(46 locations). Other inferred areas are leads only.

The second export compares Unit 56 to Unit 64 (including the Unit 63
command overlay) plus the four exact Unit 71 ViewerCommand locators.
Of 142 status changes, 30 became wired, 109 moved from unverified to
partial and three reviewer menu locations moved from unverified to missing
bindings. Unit 71 supplies corresponding commands but original menu position
and availability still need separate verification. No current platform
coverage is inferred from these historical labels.

The 554 records now include 72 wired, 150 partial, 47 missing bindings,
22 unreachable from settings, 219 unverified, 36 excluded and eight
platform-limited. Raw rows and specialized records overlap.
