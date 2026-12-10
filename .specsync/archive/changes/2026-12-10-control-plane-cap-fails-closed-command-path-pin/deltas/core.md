## Modified

### REQUIREMENT REQ-core-62

The control plane's operational view SHALL be `tob agents`: it SHALL list the
live agents from the two independent sources — the daemon's rune sessions
(the daemon seam's `status` op) and herdr terminals (`hc ls --json`) — one
row per agent naming its state and source. Each source SHALL degrade
independently and honestly: a source that cannot be asked SHALL render a
plain reason line and SHALL never silently disappear the other source's rows
or hang. The global concurrency cap SHALL live in the tob config's `[agents]
max_live`; unset or absent SHALL mean no cap (the current behavior), and an
unparseable value SHALL be refused with a plain message, never guessed. When
a cap is set, the report SHALL name the cap, the live count and the headroom;
when none is set it SHALL say so. `tob harness run` SHALL refuse when the
live count is at or over the cap, with a plain message naming the cap, the
live count and the live holders, and the refusal SHALL happen before the
checkout writer guard is claimed. The cap SHALL fail closed: when a cap is
set and either source cannot be asked, the live count is UNKNOWN and the
harness run SHALL refuse naming the cap and each unavailable source's reason
(a down source must never zero the count and let every run slip past the
cap). A quoted `max_live = "N"` SHALL be accepted as the number N. The
refusal SHALL be pinned at the real command level — the binary exits
non-zero and claims no writer-guard record (the #119 reachable lesson). (Control-plane FRD FR-1 + FR-2; the queue
and daemon drain are FR-3 + FR-4, a later slice. Satisfies TOB-12.)

Acceptance Criteria:
- `tob agents` renders one row per live agent with state and source, plus a
  reason line per unavailable source, plus the cap/headroom line (or the
  no-cap line).
- `AgentsLive.maxLive` reads `max_live` from the `[agents]` table: set, empty,
  absent and garbage-covered by pins; garbage refuses as
  `SeatsError.invalidAgentsCap`.
- `tob harness run` at the cap exits non-zero naming `N of M`, every live
  holder with its source, and `max_live`.
- The `agents` command is pinned on the registered surface.

