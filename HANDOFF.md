# Handoff — daemon-job-terminal-cleanup (Fri 2026-12-12, ~07:25 MST)

Taking over from the GLM orchestrator session. Everything below is verified state as of handoff.

## Where the work stands

**Change:** `daemon-job-terminal-cleanup` (SpecSync change, state **verifying**, definition approved)
**Checkout:** `/tmp/daemon-fix-clone`, branch `daemon-job-terminal-cleanup`, base `07b7db37` (= main, post-#125)
**Tree:** clean, all commits in. Suite **709 tests / 1 skip / 0 failures**, lint clean (both re-verified ~07:20).
**Chough session:** `2026-12-11-daemon-job-terminal-cleanup` (active), stage **build** (intent→design→plan→build advanced).

Commits (oldest first): `d28d9987` definition materialize → `133ed7a4` materialize → `ba8331f2` materialize → `a912e68c` verification record. The product commit `3fcad377` (REQ-daemon-8 fix + pins) is also on the branch.

**Human approval already recorded (do NOT re-ask):**
- Leif's "Yes" to the change definition = pi chat `01a250fe-f803-74fe-9aa6-9dfbae9a973b`, message **10112**, `2026-12-11T14:00:59.315Z`, recorded via `chough checkpoint --close-gate` (`--decided-by 0xLeif`, recorded-by noted). Gate #1 closed; approval_valid; `specsync change approve --actor 0xLeif` ran through Chough. Definition approved → verifying.

## What the fix is (one paragraph)

`DaemonRunner.runJob` spawned jobs under the seat's FIXED name `tob-<seat>` and never killed the terminal after the run; herdr terminals stay alive when their turn finishes, so each seat's daemon job could succeed once, ever (later spawns fail with hc `name_taken` — proven live with a throwaway patched build under launchd). The fix: capture sessionID, `try? harness.kill(sessionID)` after the run settles (any outcome) AND on the wait-failure path; kill failures swallowed; plus one sanitized machine-side stderr line on spawn/wait failures (REQ-daemon-8, + REQ-daemon-6 clarifier). 4 pins in DaemonTests. `DaemonJobResult` extracted to its own file for the lint ceiling. `specs/daemon/daemon.spec.md` gained `Sources/TobKit/DaemonJobResult.swift` in `files:`.

## Remaining steps (in order)

1. **Review gate (open qwen4-reviewer on the diff, then glm53-reviewer second family)** — diff range `07b7db37..HEAD` in `/tmp/daemon-fix-clone`. Use `tob hc -- run --bg --name <n> qwen4-reviewer "..."` in a scratch clone; read via `tob hc -- read <addr>`.
2. Fix any findings, re-run suite + lint, `specsync change check daemon-job-terminal-cleanup --commit` if verification stales, then **qwen4-checker** before the human gate.
3. **Human gate → Leif**: review verdict + ship. `chough stage advance --to accept`, then `chough change ship daemon-job-terminal-cleanup --list <digest from chough gate list> --gate N --decided-by "0xLeif"` — but ONLY with Leif's fresh typed yes in HIS session for THIS scope (house rule: one message closes only the gate it names; the msg-10112 yes covered the definition approval only). Citation format: `pi chat session 01a250fe-f803-74fe-9aa6-9dfbae9a973b, message <n>, <exact ISO time>` — find the message index from `~/.pi/agent/sessions/--Users-tob-Development-CorvidLabs--/2026-12-07T14-53-36-644Z_…jsonl`.
4. **Push + PR** (`--squash --delete-branch`, `GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=tag.gpgsign GIT_CONFIG_VALUE_0=false`); corvid-agent reviews on GitHub; merge needs Leif's yes on the PR.
5. **Deploy**: rebuild release (`swift build -c release`), `codesign --force --sign -`, copy to `~/.local/bin/tob`, `launchctl kickstart -k gui/$(id -u)/dev.0xleif.tob.daemon`. The RUNNING daemon is still the OLD binary — until this deploys, every daemon run after a seat's first success fails again (tonight's 02:00 dogfood re-squatted `tob-bonsai`, so TODAY's 07:30 morning-hygiene likely shows spawn-failed again; 08:00 morning-facts/weekly-facts may be fine — its terminal was killed, not re-squatted).

## Overnight results (for the morning check-in — GOOD news)

- **night-readme-recheck: done** 00:38 MST → `~/Development/_tob/knowledge/journal/2026-12-11-readme-stranger-lens-recheck-tob-0-6-0.md`
- **night-dogfood: done** 02:26 MST → `~/Development/_tob/knowledge/journal/2026-12-11-dogfood-tob-scratch-home-e2e.md`
- The pre-fix stale-terminal kill (t1sr/t1st/t1ss) is what let these run; the code fix makes it stick.

## Also open (from last night, not this change)

- Morning check-in for Leif: overnight slots + these two notes (promise made).
- Public-release audit dry run done (`~/Development/CorvidLabs/_report-facts/public-release-audit-dry-run-2026-12-11.md`) — 3 decision items for Leif.
- PR #124 (XP) merged Friday; `~/.local/bin/tob` is 0.6.0 WITH the XP change but WITHOUT the daemon fix.

## House rules reminders

- Chough drives SpecSync; never `specsync change approve/ship` directly for human decisions — approvals flow through `chough checkpoint --close-gate` / `chough change ship` with resolvable citations.
- Workers never commit-push; orchestrator writes records + commits in the one checkout (`/tmp/daemon-fix-clone`).
- `--redact` on records; never print oMLX secrets; `tob vault` for knowledge.
