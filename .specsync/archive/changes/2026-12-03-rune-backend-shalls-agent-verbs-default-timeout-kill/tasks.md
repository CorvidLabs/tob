---
change: rune-backend-shalls-agent-verbs-default-timeout-kill
---
# Tasks

- [x] T1: agent verbs resolve through the rune backend for rune-bound seats.
- [x] T2: rune default when Herdr is absent (status works, honest refusal
      shape preserved).
- [x] T3: --timeout threads into the rune wait (default 120s, capped at the
      request).
- [x] T4: idempotent kill (second kill on a reaped session is a no-op
      success, tested).
- [x] T5: live-suite rune leg driven by run configuration.
- [x] T6: README 'Rune backend' section.
- [x] T7: full swift test green (458 + new, 0 failures).
