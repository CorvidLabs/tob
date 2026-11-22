---
title: Lessons learned running local models on this Mac
date: 2026-11-21
author_model: claude-code (Claude Opus 5.5), coordinator
family: Anthropic
role: coordinator
kind: doc
tags: [lessons, chough, specsync, omlx, herdr, pi, agents, needs-review]
sources: [CorvidLabs/starling#80 and its Chough session archive, ~/local-ai-bakeoff/onboarding-2026-11-21/runs.log and scores.jsonl, ~/local-ai-bakeoff/context-tests-2026-11-21/, oMLX 0.8.2 source under /opt/homebrew/opt/omlx/libexec, commands run 2026-11-21]
agent_review: pending
human_review: pending
---

# Lessons learned running local models on this Mac

A dated log: newest first, and short. Each lesson says what happened, the rule it teaches, and where the evidence is. The detail lives in `docs/OMLX.md`, `docs/MODELS.md`, `docs/REVIEWING.md` and `docs/ORCHESTRATION.md`.

## 2026-11-22

### A pull request archives its Chough session and its SpecSync change
- **Archive before the pull request is finished.** `specsync change status` says the PR is not finished while a change is still open. After the implementation review, `chough change ship <id>` finalizes and archives the SpecSync change, then `chough doctor --fix` moves the session to `.chough/archive/sessions/<id>.md`. Do that on the same PR, before merge. Several changes on one PR are archived one at a time. CI job `Archive` fails while `.chough/sessions/` still has a session or `.specsync/changes/` still has a change, and `main` requires that check.
- **Stage labels.** The seven `chough-stage:*` labels and `.github/workflows/chough-labels.yml` come from Chough's `integrations/github/`. The workflow reads the session the PR introduces and sets one stage label.
- **This repo's workflow-v2 baseline cannot be used to archive yet.** 0.1.0 shipped `.specsync/workflow-v2-baseline.json` with cutoff `dffd25e`, which is not an ancestor of `5812e29`. `specsync change archive` refuses `quest` and `tob-vault` for that reason. A later edit of the cutoff is also refused ("baseline changed after its introduction"). Do not hand-edit that file.

## 2026-11-21

### Chough and SpecSync with local agents (Starling #55, CorvidLabs/starling#80)
- **Run a checker before every human gate.** All the Chough and SpecSync checks passed, yet `qwen38-checker` found three blockers:
  - a MODIFIED delta for REQ-StarlingCore-42 that held only the new sentences. Applied as written, it would have deleted most of the requirement.
  - two files the change would touch that weren't declared
- **Workers must never edit requirement text in `specs/*/requirements.md`.** SpecSync applies the approved delta itself.
  - Flint's hand edit, in its own words, made Leif's approval stale.
  - **The fix is to restore the file from the approval's commit** (`git checkout <commit> -- <file>`), not to rebase the delta, which would need a new approval.
  - Chough's hint suggests the rebase: CorvidLabs/chough#444.
  - The `flint-worker` template now forbids the edit.
- **Case bindings and Swift Testing.** `fledge run test` ends with "Test run with N tests in M suites passed", so `expect_output = ["tests passed"]` never matches, and a passing run is recorded as failed. Use `"suites passed"`.
- **A review needs a fresh verification.** After any code change, run `specsync change check <id>` before recording the implementation review. Otherwise: "verification project-input digest is stale".
- **Conditional approvals.** "Approve once UI tests pass" is recorded only once the condition is met, with the CI run named in `--where`. This is how #75 did it.
- **Gate review and ship.**
  - `chough change ship <id> --close-gate "<review gate>" …` ships the change and closes the review gate in one step.
  - Closing the gate on its own with `chough checkpoint --close-gate` is the "decide without shipping" path.
  - After a ship, run `chough doctor --fix` to finish the session archive.
- **Don't hand-edit SpecSync's state files.** `specsync change check` leaves `change.md` at `implementing` while `state.json` says `verifying` (CorvidLabs/spec-sync#1143).
- **Two reviewers caught the same bug by reading.** Qwen and Inkling, from different families, each found a stale UI-test assertion without running the UI tests. CI ran the UI tests later: they passed, in 29.5 min.
- **Agents never record or relay a human's decision.** The coordinator records Leif's own words. Chough shows relays only under `recorded_claims[].relayed_by`, not next to `approval_valid` (CorvidLabs/chough#442).

### oMLX
- **Give agents a sub key, not the main key.** A sub key can't reach `/admin/api/*`, so it can never read the main key. See `docs/OMLX.md`.
- **A Pi session keeps the key it started with.** After a key change, restart any older Pi session; otherwise it gets 401.
- **`secret_key` rotation:** stop oMLX, clear `auth.secret_key`, start it again. Sub keys survive.
- **The SSD cache cap is enforced per model while running, and folder-wide only when a model loads.** So the cache overshoots the cap between loads (350 GiB against 200 GB). Each load then trims the whole folder, other models' warm blocks included (jundot/omlx#5497, title corrected).
- **Reload unloads everything and aborts running requests.** An agent can sit stalled after it. Resume it with `hc interrupt <name>`, then `hc send <name> "<continue>"`.
- **The ~197K refusal didn't reproduce here.** oMLX 0.8.2 served 205K, 300K and 480K tokens (jundot/omlx#5420), most likely because this Mac's `prefill_priority` is `"context"`, not because of a fix. At 480K the reply was garbage (`</think></think>…`), and from 300K the first token took 7–10 minutes. A window the model can't use well is worse than a refusal.
- **Set a compaction reserve for thinking models.** Pi's default 16K reserve leaves about 12K tokens of output on the last turn before compaction. Use 40–48K per model (`compaction.modelOverrides`). See "Context windows" in `docs/MODELS.md`.

### Agents and Herdr
- **One clone per agent.** Read-only reviewers can run at the same time, each in its own clone.
- **Agents printed all of `~/.omlx/settings.json`** while building `tob omlx status`, which exposed the key. `~/.pi/agent/AGENTS.md` now forbids printing it; read only the value you need.
- **UI tests are slow** (~30 min on CI, longer locally). Leave them to CI and review the UI-test code by reading it.
