# Unit 64 inventory at 1bb6ab49

[Integrated table](UNIT64_GAPS.tsv) preserves all 554 Unit 56 locations in order.
It applies the 26 Unit 63 command records and the [audit](UNIT64_AUDIT.tsv)
by kind, source, occurrence and identifier together. Identically named enum
members and repeated menu entries remain independent.

| Previously unverified | Related source found | Missing configurable binding | Still unverified |
| --- | ---: | ---: | ---: |
| 162 menu entries | 75 | 3 | 84 |
| 169 preferences | 34 | 0 | 135 |

A partial row points to a related Dart symbol. It does not establish matching
menu placement, availability, persistence, default values or platform behavior.
The feature, service, persistence and test columns retain the original leads.
An unverified row still needs direct evidence for the indicated gap.
For example, reviewer add note, delete and reschedule lack configurable
bindings at this revision. Check the selected deck, deletion scope and
rescheduling scope separately when adding them. This snapshot does not
track later changes automatically.

Run `python3 tool/unit64.py --check` to check the snapshot and symbol presence.
Run `python3 -B -m unittest discover -s tool -p test_unit64.py` for invalid
locator and anchor cases. Regenerate with `python3 tool/unit64.py` after
editing evidence. Symbol checks alone cannot establish functional parity.
