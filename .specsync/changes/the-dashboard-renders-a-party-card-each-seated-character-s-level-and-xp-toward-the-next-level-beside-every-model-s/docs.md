---
change: the-dashboard-renders-a-party-card-each-seated-character-s-level-and-xp-toward-the-next-level-beside-every-model-s
artifact: docs
---

# Docs

- **`changelog.d/2026-12-12-dashboard-party-card.md`** — the release note: the
  dashboard's new Party card, where its numbers come from (the seats config, the
  scorecards and the evidence ledger for the levels; `tob omlx usage`'s daily
  history for the per-model tok/s), and the one sentence a reader needs about
  what the level does not include.
- **`specs/dashboard/dashboard.spec.md`** — the module's `files:` list gains
  `Sources/TobKit/DashboardParty.swift`, which owns the party's collection and
  the card markup. No other clause of that spec changes.
- **No user-facing document to edit.** The dashboard has no `docs/` page of its
  own; its behaviour lives in `specs/dashboard/requirements.md` and in
  `README.md`'s command table, which already lists `tob dashboard
  <install|open|run|uninstall>` and needs no new row.
- **No help text to regenerate.** The card adds no command and no flag, so the
  ArgumentParser-rendered surface (REQ-core-44) is unchanged.
- **`.chough/cases/dashboard.party.cases.toml`** — the module's case bindings,
  beside `.chough/cases/dashboard.usage-trend.cases.toml`, so `chough cases run`
  executes the party pins from the repository's case store.
