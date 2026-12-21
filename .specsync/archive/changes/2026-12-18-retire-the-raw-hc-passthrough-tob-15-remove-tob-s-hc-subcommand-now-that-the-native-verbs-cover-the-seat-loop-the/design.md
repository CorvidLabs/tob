---
change: retire-the-raw-hc-passthrough-tob-15-remove-tob-s-hc-subcommand-now-that-the-native-verbs-cover-the-seat-loop-the
artifact: design
---

# Design

No visual surface: this change removes a CLI subcommand and adds an entry-point
refusal; there is nothing to prototype or render. The design lives in the
requirement delta (deltas/core.md) and the plan (plan.md).

The one structural decision worth recording: the retirement is a removal with a
tombstone, not a stub. `struct Hc` and its registration are deleted — `hc`
vanishes from the registered tree and from `tob --help` — and `Tob.main()`
gains one intercept line (the established `interceptUsageClaim` /
`wantsVersionFlag` pattern) that answers an argv whose first token is `hc`
with one plain stderr line naming the replacement verbs and exit 1, before
parse and before the XP pay site. The refusal seam (`HcRetirement`) lives in
`Sources/tob/Commands/Harness.swift` where the passthrough lived, pure over
argv so the entry point is testable, and never touches `HcClient` — the
intercept and the internal hc consumers cannot meet. The guide's launch block
keeps its roster-derived shape (one `tob harness run <seat>` line per member,
template named) so the byte-derived guide property and the WordingDriftTests
seat-name pins hold.
