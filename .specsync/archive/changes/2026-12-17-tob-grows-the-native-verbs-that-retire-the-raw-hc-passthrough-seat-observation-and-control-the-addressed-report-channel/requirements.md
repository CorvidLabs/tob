---
change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
artifact: requirements
---

# Requirements

Canonical requirements touched (deltas in `deltas/core.md`, applied on
approval):

- **REQ-core-63 (added)** — seat observation and control over the seat's
  resolved backend: `agent read|wait|interrupt|rm`, the addressed report
  channel (`send --address`), the session-level idle settle mapping to
  `.done`, plain `not_found` refusals, the honest rune refusals. Satisfies
  TOB-15.
- **REQ-core-64 (added)** — the `tob task` family (`run|read|wait|stop|rm`)
  for one-off non-seat command runs over the Harness trait, honoring the
  `[agents] max_live` cap (fail closed, before the writer guard) and the
  one-writer-per-checkout guard with a session-scoped hold. Satisfies TOB-15.
- **REQ-core-56 (modified)** — the one-writer guard gains the task family's
  session-scoped hold: `--bg` (or a fired foreground wait bound) holds the
  checkout under the session; a settled hold is pruned by the next run, fail
  closed when the backend cannot be asked. `harness run`'s non-consultation
  of session holds is a stated known limit.
- **REQ-core-62 (modified)** — `agents --json` (rows with session address,
  cap view, per-source reasons) and `--all`; an encode failure of that
  surface refuses plainly instead of printing `{}`.
- **REQ-core-41 (unchanged, noted)** — the new paying verbs
  (`task run|stop|rm`, `agent interrupt|rm`, `harness run`) are instances of
  its existing general rule; the text does not change.

No requirement outside `core` is touched; no `specs/*/requirements.md` file
is hand-edited (the delta carries the new/modified text; SpecSync applies it
on approval).
