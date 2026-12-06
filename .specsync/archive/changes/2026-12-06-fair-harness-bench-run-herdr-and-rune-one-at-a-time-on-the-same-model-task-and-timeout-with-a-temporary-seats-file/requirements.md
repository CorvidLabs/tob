---
change: fair-harness-bench-run-herdr-and-rune-one-at-a-time-on-the-same-model-task-and-timeout-with-a-temporary-seats-file
artifact: requirements
---

# Requirements

R1. The bench runs one backend at a time: Herdr first, stopped, then Rune.
    Only one seat exists at a time (temporary seats file); no other generation
    runs on the bench model during a run.

R2. Both runs use the same model (Qwen4 35B, the reviewer model), the same task
    prompt, and the same timeout. The task is long enough to settle a real turn
    (multi-step, ending in a written artifact), not a one-line probe.

R3. For each backend the report records: done or not, elapsed seconds, tok/s
    measured from that session itself, and whether any malformed tool call
    occurred.

R4. Rune tok/s never comes from oMLX's machine-wide counter or daily averages.
    If the rune session exposes no per-session rate, the sampler is fixed first
    (code change in this change) and the report states that the fix happened.

R5. `~/.config/tob/tob.toml` is not modified. No real seat is touched. No
    default switch happens inside this change; the report stops and waits for
    Leif.

R6. The report is written as a file in the repo and its numbers come from
    commands actually run, with the real output.