# Research
- Outside review of main 158ddc7 (handoff brief, 8 items).
- Astra: macos-14 hosted images retired 2026-11-02 → macos-15; tag pushes are
  NOT gated by branch protection → release must leave self-hosted.
- Fable: fork PRs execute their own workflow file (runs-on included) → the
  approval setting is the day-one gate; specs/ci is the right module home.
- Dep visibility (verified via gh): AppState/Scribe/Plugin/Cache/chough/
  spec-sync/fledge PUBLIC; herdr-core not on GitHub (local app).
