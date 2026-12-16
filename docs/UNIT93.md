# Unit 93: full parity evidence index

`python3 tool/unit93.py` writes a deterministic TSV to stdout. It retains the
Unit 72 four-part locator and all source metadata, then adds an exact Unit 75
preference join, documentary reference leads, and a conservative verification
status. `python3 tool/unit93.py --check` validates the output and prints compact
counts. The output is intentionally generated rather than checked in: it is a
large derived view and the source inventories remain authoritative.

The generator requires 3,242 unique Unit 72 locators and preserves their order.
Preference joins use `(source, occurrence, ref)` exactly; this produces 289
matches including 39 keyless containers. Duplicate, missing or unused
preferences and missing referenced feature, service, test or module files
fail generation. Use the last seven columns alongside unit75_match.

* The original classification, note, platforms, anchor and test path describe
  the historical inventory. Earlier missing-binding notes can be superseded
  by newer control evidence. The index never promotes a device test result.
* review_status and review_evidence describe the narrower current check.
  control-entry records a symbol in the Flutter controls, not dispatch,
  equivalence of gestures, or a test pass. In particular the preview flag
  chooser is shared. The four Unit 71 cases keep their original evidence.
  route-anchor checks a current code reference. related-case maps a specific slice of an upstream source or test, leaving unmatched assertions open.
* All 36 exclusions retain the script restriction. See UNIT92_DIAGNOSTICS.md
  for the eight limited actions and 22 historical settings gaps. Of the latter,
  15 have command controls and seven have manual alternatives to old settings.
  policy-reviewed covers developer and reporting settings. inventory-only
  confirms the preference join only. Check classification for remaining gaps.
* module_lead and module_test_lead are reading suggestions from a fixed
  module map. They do not establish a per-locator test. For example the
  system module includes unrelated Android components. Upstream source
  and test hashes identify input files only. An unverified row needs direct
  comparison before crediting a feature, a test or any of the six platforms.

Run the regression suite with
`python3 -B -m unittest discover -s tool -p test_unit93.py`.

For the handoff use `python3 -B tool/unit93.py --upstream /path/to/Anki-Android`.
This checks the exact SHA-256 of all 833 source and 562 upstream test inputs
and adds method-name leads (Kotlin pattern, first 2,000 characters, may include
helpers and miss declarations). Without that tree the last field is a dash.
Every unresolved entry includes its own locator and the comparison still
needed for that type of entry. These are open checks, not completed audits.

All 380 dynamic action-reference locators have a script restriction, a related
case or a surface-only comparison. The script-restricted references do not
change the original 36 exclusions. The latter identifies a shared screen or
model worth inspecting and its remaining question. It does not establish
that an individual action exists, or that a test class has a Dart equivalent.
For the Unit 76 deck actions the index checks the specific provider or
picker anchor and links the rename validation test. Menu position, host
restrictions and the originating Android visibility predicates still need
separate runtime checks. A missing mapping stays open even if its parent
module passed tests.

For unmatched locators the tool looks up the exact final identifier token
in Dart files in root, apps/anki and packages/* lib and test trees. It skips
l10n, .pb.dart and .g.dart. The first hit per tree category is only a text
lead, possibly in comments. No match means no equal spelling in this scan.
Neither result measures parity. The limited-host cases distinguish the
Android instrumentation and worker contracts from available Flutter paths.

The area-only suffix on open rows identifies a checked boundary of the
inferred module. It is deliberately distinct from a related-case mapping.
For example the shortcut mock does not verify unrelated system integrations.
