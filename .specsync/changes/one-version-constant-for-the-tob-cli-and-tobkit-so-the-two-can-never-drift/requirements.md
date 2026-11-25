---
change: one-version-constant-for-the-tob-cli-and-tobkit-so-the-two-can-never-drift
artifact: requirements
---

# Requirements

R1 (single constant): exactly one version constant SHALL exist: a public
static `TobKit.version`. The CLI's `CommandConfiguration` version, the
`TobKit` instance `version` property, and every other version print in the
CLI (e.g. `tob env`) SHALL read that constant. No second literal version
string may live in the CLI target.

R2 (no behaviour change): `tob --version` prints the current version (0.3.1
at this change), and `tob env` prints `… v<version>` exactly as before.
