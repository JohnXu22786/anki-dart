# Unit 88: Statistics and reports

Statistics are loaded from Anki Core's `StatsService.graphs` when Core owns the
collection. The request carries the deck/search expression and selected 7, 31,
or 365 day range. The report screen exposes card totals, today's answer count
and accuracy, review history, Core graph data, graph preferences, search links,
and PDF export.

The SQL-backed fallback is intentionally narrower. It calculates current card
counts from the selected cards and review history from revlog rows, applying
the local calendar day and requested day window. An unfiltered report keeps
historical answers for cards no longer in the current card set; a filtered
report includes history only for cards matching the selection. Manual and
rescheduled revlog entries are excluded from graded answer totals.

The fallback cannot reproduce Core's added-card, interval, ease, FSRS,
retrievability, future-due, or long-term retention graphs from its current local
inputs. Those fields remain empty in that mode. Browser/web deployments also
depend on server-provided statistics; PDF generation or delivery can be
unavailable and is surfaced as an export error.
