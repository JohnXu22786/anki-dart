# Unit 95: behavior-oriented full index

`python3 tool/unit95.py` builds a deterministic TSV over the Unit 93 generator.
It preserves every four-field locator and all upstream/source metadata, exact
289 preference joins, review evidence, limitation, and test/module leads. The
additional `behavior_group`, `planned_owner`, and `group_locators` columns
support deduplicated planning without deleting evidence rows. Matching menu or
action identifiers in explicitly mapped screen families share a group but retain each source and occurrence; source
and test classes remain separately addressable. Grouping is a navigation aid,
not proof that platform behavior or assertions are equivalent.

Use `python3 tool/unit95.py --check` for counts and
`python3 -B -m unittest discover -s tool -p 'test_unit95.py'` for regressions.
Pass `--upstream /path/to/Anki-Android` to validate pinned source hashes and
include declaration leads. The row-level review status and limitations remain
the authority for what has and has not been checked. Owner suggestions are
provisional and must be corrected from the actual call path by the owning unit.

## Supplemental planned work

The approved V10 plan is the dispatch
reference. Unit 95 also carries forward unresolved V9 and main-branch gaps for
triage: no-locator scheduling behavior, platform-specific file/media and
notification capabilities, and server-dependent Web sync. These remain open
until an owning unit attaches call-site, test, and host evidence. Web sync
continues to use the existing self-hosted/server boundary; no unsupported
server capability is represented as implemented. The plan's unit ownership is
a route for investigation, not an assertion of completion.

## Supplemental evidence and limitations carried into V10

| Evidence | Unit 95 implication | Provisional owner |
| --- | --- | --- |
| `docs/UNIT94.md`, “Builds and journeys” and “Reproduce the local checks” | Android/iOS/macOS/Windows device journeys were unavailable; Linux native GTK build lacked GTK 3 development files. Do not mark those hosts passed from Flutter tests. | 96, 120 |
| `docs/UNIT94.md`, host table and browser results | Web Chromium/Firefox/WebKit loopback checks passed for the pinned snapshot; physical mobile browsers and OS notifications remain unverified. | 102, 115, 120 |
| `docs/UNIT94.md`, sync note | AnkiWeb account and third-party sync authorization were not used; self-hosted sync tests do not imply official service permission. | 101 |
| `docs/UNIT93.md`, “limited-host cases” and `docs/UNIT92_DIAGNOSTICS.md` | Manifest/worker, permissions, background scheduling and host callbacks need platform evidence; code references alone cannot promote them. | 115–117 |
| `docs/UNIT93.md`, preference join and settings gaps | Exact Unit 75 join identifies 289 legacy preference positions, not migration or runtime parity. | 103 |
| `docs/UNIT93.md`, action-reference limits | Dynamic menu visibility, selection conditions, and originating Android predicates remain unverified even when a shared route exists. | 104–109 |
| `origin/main` at `8229c9b61a245e235db93624b72c9a5221aaf21f` | Main branch includes the latest integrated browser selection/editing journey (`8229c9b6`); index regenerates from this checked-out source rather than freezing earlier Unit 93 data. | 95, 107 |

These are explicit open constraints, not feature claims. Web sync requires the
server protocol and available service support; locator-free scheduling and
other newly discovered behaviors belong in Unit 119's supplemental locators
until there is concrete source evidence to attach. Area ownership is mapped to
V10 units 96–119; preference and test-source rows are routed to 103 and 96.

See [the capability matrix](../apps/anki/docs/feature-capabilities.md).
Scheduling, rollover and FSRS belong to 97. Unit 102 owns Web offline and
incremental transport checks. SQLite batch actions belong to 108, CSS and
audio to 111. Unit 119 reconciles all supplemental findings with the index.
Multimedia crop groups menu visibility and handler references. AudioVideoFragment hides crop. Only MultimediaImageFragment handles it. Restart dispatch still depends on the selected media type.
