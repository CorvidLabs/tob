# Delta — core

Council round-5 convergence (2026-11-30): both advisors independently named
the stranger-first surface as the one thing that makes tob a 9/10 — fable: a
`tob onboard` that takes a fresh Mac to a working seated party in under five
minutes; astra: generate help/usage/error-hints from the command definitions
so docs cannot drift (the F3/F12/F13 class). Leif approved the definition
2026-11-30 ("I approve both of those").

## Added

### REQUIREMENT REQ-core-43

Tob SHALL provide `tob onboard` (Sources/tob/Onboard.swift) that takes a
fresh Apple Silicon Mac with a local model server (oMLX first; any
OpenAI-compatible endpoint the user configures second; never a silent cloud
default, TOB-5) to a working seated party in under five minutes: doctor
checks (server reachable, a model listed, tob binaries found), a seats config
written with user approval (or `--yes` defaults), one real quest driven
through the real backend, the first witnessed XP row recorded in the ledger,
and `tob ledger verify` passing — ending with a printed summary of what was
proven and where every artifact lives. Every onboard step that cannot be
completed SHALL stop with a plain named reason (TOB-6), leaving no
half-written config; a re-run starts clean.

Acceptance Criteria:
- On a temp HOME with the live oMLX server, `tob onboard` completes inside
  five minutes, ends with `tob ledger verify` green, and prints the summary.
- With the server unreachable, onboard stops at the doctor step with a plain
  reason and writes no seats config.
- With the user declining the seats write, onboard stops cleanly; a re-run
  starts from scratch without stale state.
- The first witnessed XP row is visible in `tob ledger list` and the character
  panel after onboard.

### REQUIREMENT REQ-core-44

Tob SHALL generate help text, usage strings, error hints and the README
command table from the same source as the registered ArgumentParser command
definitions, so the documented surface cannot drift from behavior (the drift
class that produced review findings F3/F12/F13). A test SHALL assert the
rendered help tree matches the registered surface; golden panels regenerated
from the same source SHALL stay byte-stable; hand-editing rendered help text
SHALL be a review-blocking finding (recorded in docs/DEVELOPERS.md).

Acceptance Criteria:
- The rendered help tree equals the registered command surface (test).
- Every error hint that suggests a command names a command that exists in the
  registered surface (test over all hints).
- Existing golden panels stay byte-stable after regeneration, or their
  fixture updates are noted in the commit that regenerates them.
