---
kind: bug
id: 2026-11-22-leak-guard-flags-the-repo-s-own-directory-name-in-declared
aliases: []
title: leak guard flags the repo's own directory name in declared affected paths
status: open
classification: unclassified
scope: in-scope
impact: Not yet assessed.
criteria: []
requirements: []
cases: []
evidence: []
receipts: []
environment: chough 0.6.3, specsync 6.4.1, this Mac (M5 Ultra), branch chore/vault-change
revision: 400903a737f50f0256db6eb67aba961b5a9cfb70
found_by: unknown agent (hc t12f) (manual report)
session: 2026-11-22-vault
actor:
  - terminal: t12f
related: []
created: 2026-11-22T04:44:39Z
updated: 2026-11-22T04:44:39Z
---
# leak guard flags the repo's own directory name in declared affected paths

**What happened:** chough doctor reports permanent leak findings (host-name) on .specsync/changes/<id>/state.json affected_paths entries such as the CLI's main source file and the pi extension files, because this Mac's host name is the same word as the project's source directory; the paths cannot be reworded without breaking the approval ownership check

Actual: 3 permanent leak findings; rewording is impossible without failing the ownership check; ready still exits 0 but doctor never reaches 0 findings for this repo

**Steps:** Trigger: chough doctor in the tob repo with a change whose affected_paths include the tob source directory and the pi extension file names

**Expected:** either the leak scan exempts repo-relative paths that the approval ownership check itself requires, or there is a supported redaction that keeps the ownership check working

**Why it matters:** Not yet assessed.

**Fix:** Not fixed yet.

## Log

- 2026-11-22T04:44:39Z · Reported (manual report) · by unknown agent (hc t12f)
- 2026-11-26 (q-10 depth, session 2026-11-26-q-10-depth) · Second manifestation: a `chough doctor --fix --redact` pass over-redacted the project's own name inside `.chough/cases/core.agent-panel.cases.toml` (`Sources/<redacted:host-name>/<redacted:host-name>.swift` → `Sources/<redacted:host-name>/<redacted:host-name>.swift`, `.build/debug/<redacted:host-name> agent status` → `.build/debug/<redacted:host-name> agent status`), corrupting a recorded case (path and steps unresolvable). GLM second-family review finding M2; Leif relayed via t14z (morning fix round): `'tob' is the project's own name in its own repo, not a host leak; restore the literals` — restored in both character case files (core.agent-panel.cases.toml, core.character.cases.toml). Until the leak scan exempts repo-relative project paths, committed case files will carry permanent host-name findings on those literals; treat those specific findings as this false positive.

## Erratum 2026-11-27 (t14z)

This record's own body was damaged by a later `chough doctor --fix --redact`
pass (commit 36424ca): the corruption description's literals became
placeholders themselves, destroying the before/after evidence in this file.
The literals above are placeholders-of-placeholders and stay as-is (records
are not rewritten); the evidence lives in the case files' erratum-free history
(git show 4ca5cda:.chough/cases/core.agent-panel.cases.toml) and in the Fable
r8 report (/tmp/reviews/fable-round8.md). The doctor redaction pass that caused
this ran because the false-positive finding was treated as actionable; the
exemption this bug asks for is still the real fix (chough upstream).
