---
change: fair-harness-bench-run-herdr-and-rune-one-at-a-time-on-the-same-model-task-and-timeout-with-a-temporary-seats-file
artifact: plan
---

# Plan

## Approach

1. Inspect the existing samplers: `PartyDps` (oMLX usage + hc screen samples),
   `RuneHarness`/RuneCore, and whatever the rune session persists. Determine
   whether a rune session has a per-session token rate. If not, add one: sample
   the rune session's own output counters (or pi's per-turn usage lines) so the
   rate belongs to that session, not the server.
2. Build a temporary seats file defining exactly one bench seat bound to
   harness = herdr, model Qwen4 35B. Run the bench task through the party/
   harness path, record elapsed, done/fail, tok/s from the session, malformed
   tool calls. Stop the seat and confirm nothing is generating.
3. Switch the same temporary seats file to harness = rune (same seat name,
   same task, same timeout). Run again with the same recording.
4. Write the bench report with both rows and a statement of where each tok/s
   came from; stop.

## Out of scope

- Switching the real seats or `~/.config/tob/tob.toml` to rune.
- Removing hc from `HerdrHarness`.
- Repository visibility, the menu bar, PR #99.
- Pieces 2–4 of Leif's order (persistent rune workers, party TUI, default
  switch) — separate changes.

## Steps

1. Read PartyDps, RuneHarness, RuneCore session state; decide the per-session
   rune rate source; implement + test the sampler fix if needed.
2. Author the temporary seats file and the bench task; verify no other model
   traffic (oMLX status shows the bench model idle before each run).
3. Herdr run: launch, poll, record, stop, verify stopped.
4. Rune run: same, with the fixed sampler.
5. Write the report; run `specsync check`; present both rows to Leif and stop.

## Risks

- The rune session may persist no per-token counters at all; then the fix is a
  sampler over the PTY transcript or pi's usage lines — contained, tested.
- Another seat could start generating mid-run and skew nothing we measure
  (we use per-session counters), but could still slow the GPU; the bench
  checks the model is idle first and runs one seat at a time.
- A run may time out or crash; the report records done/not-done honestly and a
  single retry is allowed if the harness itself failed (not the model).

## Constraints consulted

- Lesson: test the real path — the sampler must read the session the way
  `tob agent status` will, not a private side channel.
- TOB-2/TOB-8: bench drives through tob's own commands, no ad-hoc scripts
  where a tob command exists; TOB-4: no secrets in the report.
- Hard lesson: never start long-running processes inside `$( … )`.

