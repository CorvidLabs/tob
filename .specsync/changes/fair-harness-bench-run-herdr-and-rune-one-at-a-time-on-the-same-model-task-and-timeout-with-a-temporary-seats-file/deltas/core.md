# Delta — core

## Added

### REQUIREMENT REQ-core-53

The harness bench SHALL run the same model, the same task and the same timeout
on each backend (herdr, then rune), one seat at a time from a temporary seats
file, and SHALL record per backend: done or not, elapsed seconds, tok/s taken
from that session itself, and whether any malformed tool call occurred. Rune
tok/s SHALL NOT come from oMLX's machine-wide counters or daily averages; if a
rune session exposes no per-session rate, the sampler SHALL be fixed so it
does before any comparison is reported. The real seats configuration SHALL NOT
be modified by the bench, and the bench report SHALL state where each rate
came from.

Acceptance Criteria:
- Both runs use one temporary seats file each with exactly one bench seat, the
  same model and task text, and the same timeout value.
- The report has one row per backend with done/elapsed/tok-s/malformed, and
  names the provenance of each tok/s (session-owned counter, not oMLX usage).
- If the rune session had no per-session rate at bench time, a sampler fix
  with a unit test exists in this change and the report says so.
- The real seats config is byte-identical before and after the bench.
- The report ends the change: no default switch happens inside it.