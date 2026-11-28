# Plan

## Approach
Build in dependency order: (1) seats-config reader + character roster
replacement; (2) cross-process outcome persistence under the harness trait;
(3) roles + party file + cast with requirement refusal; (4) the 9.2 agent
commands; (5) council fanout; (6) XP kinds from records evidence. Each step
lands with tests; specs are written for the new party module as the code
lands (delta-first where the design doc already pins text).

## Out of scope
The deferred list in context.md; cloud/other profiles; rune backend (Track D,
separate change); the visibility switch.

## Steps
1. Seats config reader (TOML, TOB_SEATS) + roster wiring in agent status.
2. Harness outcome persistence (files under the tob workspace keyed by seat).
3. Party file format + roles + `tob party cast` + refusal paths.
4. `tob agent <name> do quest|status|send|stop` via the trait.
5. `tob agent party <party> "<message>"` council fanout.
6. XP award kinds from records evidence.
7. specs/party/ module spec + deltas; tests green throughout.

## Risks
- The 9.2 commands' session model may collide with deferred quest-board
  semantics — stop and stand in if so (context.md).
- Council fanout timing depends on seat harness liveness; verdict files give
  a durable collect point, but a dead seat must degrade plainly.

## Constraints consulted
- Leif's four interview decisions (verbatim in approvals.json).
- docs/DESIGN-party-layer.md sections 5.6, 9.2, 9.3; docs/DESIGN-character-layer.md §4.
- The work plan's stop-and-ask list (no deferred parts without asking).
