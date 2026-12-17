---
change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
artifact: plan
---

# Plan

## Approach

Build the verbs over the existing Harness trait — no new transport. Each
verb is a registered ArgumentParser subcommand that resolves the seat's
backend (herdr over the `hc` binary; the daemon-owned rune backend when the
daemon serves) and calls the trait; every verb returns honest exit codes
(0 done, 1 refusal, 2 invalid input, 3 hc failure, 9 human gate, 124 the
honest timeout). Tests drive the real command handlers (`Agent.command(...)
.parseAsRoot().run()`) against a fake `hc` on PATH whose JSON shapes are
recorded live captures, plus a fake daemon on a short home for the rune leg —
no mock-server harness. The writer guard gains a session-scoped hold that
follows the task (not the spawning pid) so a backgrounded run keeps its
checkout until the session settles; the hold is recorded under the session's
name/address in the same rendezvous directory, pruned fail-closed against
the backend. XP hooks pay for writes only (TOB-10). The first implementation
slice (commit 5202e95) and the review fixes (REVIEW-q142 F1-F8) are one
declared scope: the fixes land before approval, so what gets approved is the
shaped-up behavior.

## Out of scope

- Removing `struct Hc` / the raw passthrough (inventory step 6 — a declared
  follow-up once these verbs prove out; TOB-15 endgame).
- Inventory plan step 5 (README/docs/roster templates' "run `hc`/`tob
  harness`" step, seat-status wiring in the templates) — the session's scope
  is steps 1-4.
- `put`, `label`, `events`, `keep` (Leif deferred them, 2026-12-16).
- `hc attach` in tob (stays human-only), trust dialogs and keys (stay on
  `hc`) — Leif's decisions.
- The queue and daemon drain (FRD FR-3/FR-4, a later slice).
- `tob harness run` consulting task session holds (stated known limit in the
  REQ-core-56 delta).

## Steps

1. Session + criteria binding (`2026-12-16-q-14-2-native-verbs`: TOB-15,
   TOB-10, TOB-12); read the repo's AGENTS.md files and the inventory.
2. First slice on `feat/tob-native-verbs` (commit 5202e95): seat
   observation/control (`agent read|wait|interrupt|rm`), the addressed
   report channel (`send --address`), the `task` family
   (`run|read|wait|stop|rm`) over the Harness trait, `agents --json`/`--all`,
   the XP hooks (task run/stop, agent interrupt/rm, harness run).
3. Review fixes (REVIEW-q142):
   - F1: session-scoped writer holds in `GitWriterGuard` (record, relabel,
     prune; fail closed) + `Task.swift` claim/dispose around the run; the
     missing concurrent-`--bg` test; the doc claim kept true by the hold.
   - F3: `task rm` pays XP (parity with `agent rm`).
   - F4: the session-level idle settle maps to `.done` (agent + task).
   - F5: hc `not_found` refuses plainly (one line, names the target and
     `tob agents --all`), never the raw JSON blob.
   - F6: trailing newlines on the four files.
   - F7: `agents --json` encode failure is a plain stderr refusal + exit 1,
     never `{}`.
   - F8: the named test gaps (cap headroom, cap-before-guard ordering, rune
     addressed send, agents --json both sources, two concurrent bg runs,
     foreground-timeout hold + prune).
4. Records: this change + `deltas/core.md`, the case file
   (`.chough/cases/core.native-verbs.cases.toml`), the changelog entry, the
   core spec's `files:` ownership list (fix-19 precedent).
5. Checks: `swift build`, `swift test` (full), `fledge run lint`, the red
   checks proving each behavior fix's test fails without it.
6. Ready check + checkpoint binding; stop before the human scope approval.

## Risks

- The session hold shares the guard's rendezvous dir with pid records:
  `liveHolders` must skip `session-*` files or a stale session record could
  refuse a run forever (mitigated: skipped + boot/pid-gated backstop prune).
- Race between the cap check and the spawn: pre-existing for `harness run`
  (same shape), not worsened; the ordering fix (cap before guard claim) keeps
  a refused run from leaving a record behind.
- The idle→done mapping could mask a genuinely unfinished turn: it applies
  only to the session-level wait (hc `status` idle), which by definition has
  no running turn; the turn-level mapping is unchanged.
- `specsync check --strict` carries pre-existing failures (ci spec exports +
  draft-spec scaffolds) unrelated to this diff; the ship path must clear
  them, this change does not introduce them.

## Constraints consulted

- REQ-core-56 (one writer per checkout), REQ-core-62 (cap, fail closed),
  REQ-core-41 + TOB-10 (XP pays writes, never reads), TOB-6 (plain
  refusals), TOB-15 (no raw hc on the path).
- House rules: never hand-edit `specs/*/requirements.md` (the delta carries
  the text); changelog.d entry per change; trailing newlines on every
  touched file; `export PATH="$HOME/.cargo/bin:$PATH"` before `fledge`.
- The repo's AGENTS.md local-agent rules: no push, no PRs, no gates without
  the human; worker builds, gates and ship stay with the human/orchestrator.
