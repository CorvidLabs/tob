# Requirements

- REQ-party-1 (seats config): characters are read from
  `~/.config/tob/seats.toml` (`TOB_SEATS` override). The hard-coded
  three-model list is removed from code; a missing or empty config means an
  empty roster with a plain pointer to the documented format — never a
  built-in example roster.
- REQ-party-2 (honest empty state): a configured character with no evidence
  renders an empty sheet at level 0 with n/a stats; no fixture or sample
  scorecard is loaded by default.
- REQ-party-3 (roles and party file): roles are declared in the party file;
  `tob party cast` binds roles to configured seats and refuses with a plain
  message a cast that breaks a role's hard requirements; the agent panel's
  party line shows the real cast party.
- REQ-party-4 (agent commands): `tob agent <name> do quest | status | send |
  stop` work through the harness trait; sessions outlive the starting
  command, which requires cross-process outcome persistence built first.
- REQ-party-5 (council): `tob agent party <party> "<message>"` fans the
  message to advisor seats in turn, collects each verdict file, and prints
  every reply plus a disagreement line when verdicts differ.
- REQ-party-6 (XP kinds): award kinds beyond the two live ones are fed from
  real evidence only (merged-PR records, review verdicts, gate outcomes,
  tok/s samples); a stat with no evidence stays n/a; XP never influences
  dispatch, prompts or ranking.
