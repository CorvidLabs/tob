---
change: stranger-first-surface-a-tob-onboard-command-that-takes-a-fresh-apple-silicon-mac-with-a-local-model-server-to-a
artifact: docs
---

# Docs

- README.md: `tob onboard` gets a top-of-file Quickstart block (the 5-minute
  path) and the command table gains the onboard row, generated from the same
  source as the parser (R3) rather than hand-written.
- docs/ONBOARD.md: new — the full stranger walkthrough: prerequisites, what
  each onboard step proves, where every artifact lives (seats file, ledger,
  quest store), and how to read the first XP row.
- docs/DEVELOPERS.md: the surface-generation rule — help/error-hint strings
  are generated from command definitions; hand-editing rendered help text is
  a review-blocking finding.
- CHANGELOG.md: Unreleased/Added entry for `tob onboard` and the generated
  surface.
