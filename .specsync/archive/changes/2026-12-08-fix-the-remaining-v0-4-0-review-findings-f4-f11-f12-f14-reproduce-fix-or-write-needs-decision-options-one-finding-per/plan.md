---
change: fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
artifact: plan
---

# Plan

## Approach

One finding per commit, each commit message starts with its finding number. For each
finding: reproduce on macOS against the real build (a failing test or a real command
run), then fix in source with a test that fails before and passes after. F14 is fixed
or written up as needs-decision with options in this change's docs if it is a judgement
call. Full `swift test` green after every commit; CHANGELOG [Unreleased] + README
updated to match shipped behaviour in the final docs pass.

## Out of scope

- The ten findings already fixed (F1-F3, F5-F10, F13) — their commits exist on this
  branch and are not reworked here.
- Any requirement-text change (REQ-records-011 and friends live in the chough repo's
  own lifecycle, not tob's).

## Steps

1. **F4** (harness, send/wait turn handles): reproduce the resend/unobserved gap, fix
   the backend so a retried send never resends and an unwaited turn records
   `.unobserved`, per docs/DESIGN-harness-layer.md. Commit `F4: …`.
2. **F11** (party, solo-machine independence): reproduce the weight/downgrade gap, fix
   per docs/DESIGN-party-layer.md (distinct weights, queue-not-downgrade, named
   degraded path). Commit `F11: …`.
3. **F12** (provider, off-argv keys): reproduce, add the key-store command and the
   masked-key 401 caution per docs/DESIGN-provider-layer.md. Commit `F12: …`.
4. **F14** (wording drift): reproduce; fix, or write needs-decision options in
   docs.md. Commit `F14: …`.
5. **Docs pass**: CHANGELOG [Unreleased] entry per fixed finding, README to match;
   full `swift test` green with the real count restated.

## Risks

- The four findings' exact texts are reconstructed from design docs and the session
  objective, not from Fable's original report (not in this checkout); if a fix's shape
  disagrees with the finding, stop and write needs-decision options instead.
- Native `chough change check` refuses while this change is draft; verification stays
  at the repository checks (fmt, lint, swift test) until Leif approves scope.

## Constraints consulted

- Session objective (chough session 2026-11-29-v040-f1-f14): fix/reproduce/needs-decision
  split, one finding per commit, green suite, docs to match, no agent-recorded gates.
- docs/DESIGN-harness-layer.md (F4), docs/DESIGN-party-layer.md (F11),
  docs/DESIGN-provider-layer.md (F12), docs/DESIGN-party-layer.md wording notes (F13
  class) for F14.
