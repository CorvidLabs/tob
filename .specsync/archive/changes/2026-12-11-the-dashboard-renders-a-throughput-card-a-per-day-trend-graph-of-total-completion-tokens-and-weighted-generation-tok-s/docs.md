---
change: the-dashboard-renders-a-throughput-card-a-per-day-trend-graph-of-total-completion-tokens-and-weighted-generation-tok-s
artifact: docs
---

# Docs

- **`changelog.d/2026-12-11-dashboard-throughput-card.md`** — the release note:
  the dashboard's new throughput card, where its numbers come from
  (`tob omlx usage`'s daily history), the weighting rule in one line, and that
  the card is hidden until a second day is recorded.
- **`specs/dashboard/dashboard.spec.md`** — the module's `files:` list gains
  `Sources/TobKit/DashboardUsageTrend.swift`, which owns the aggregation and the
  card markup. No other clause of that spec changes.
- **No user-facing document to edit.** The dashboard has no `docs/` page of its
  own: its behaviour is specified in `specs/dashboard/requirements.md` and
  surfaced in `README.md`'s command table, which already lists
  `tob dashboard <install|open|run|uninstall>` and needs no new row (no new
  command, no new flag).
- **No help text to regenerate.** The card adds no command and no flag, so the
  ArgumentParser-rendered surface (REQ-core-44) is unchanged.
