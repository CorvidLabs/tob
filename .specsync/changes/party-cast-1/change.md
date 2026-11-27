---
id: party-cast-1
state: approved
type: feature
base_commit: 91becbe5cf3255c025d531619aec718c13668812
---

# Party-cast-1

## Intent

party-cast-1

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- tob agent status reads characters from ~/.config/tob/seats.toml (TOB_SEATS override) instead of the hard-coded three-model list; a seat with no evidence shows an honest empty sheet at level 0; roles + a party file exist and tob party cast binds roles to configured seats, refusing with a plain message a cast that breaks a role's hard requirements; the panel's party line shows the real party; tob agent <name> do quest | status | send | stop work through the harness trait with sessions outliving the starting command (cross-process outcome persistence built first per the harness design); tob agent party <party> "<message>" fans out to advisor seats in turn, collects verdict files and prints each reply plus a disagreement line; swift test passes with new tests pinning all of it.

## No-spec Rationale

Not applicable
