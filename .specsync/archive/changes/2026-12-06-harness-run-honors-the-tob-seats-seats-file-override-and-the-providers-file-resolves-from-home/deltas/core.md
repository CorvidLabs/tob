## Added

- (none)

## Modified

### REQUIREMENT REQ-core-25

tob SHALL resolve seats from `~/.config/tob/tob.toml` `[seats.<name>]`
(fields: `runtime`, `model`, `provider`, `harness`). The `TOB_SEATS` file
override names the roster and SHALL reach every resolver, `tob harness run` and
`tob seat show` included. Resolution SHALL be by explicit binding only: no
environment variable other than the seats-file override, and no global pointer,
may change a resolved seat's provider or harness (TOB-5 as amended). The
providers file SHALL resolve from the config home, which follows
`TOB_CONFIG_HOME`, and never from the seats-file override. Unknown seat,
harness or provider names SHALL exit non-zero with a plain message naming the
problem (TOB-2, TOB-6). Seats reference provider profiles by name only; no key
material is read in this slice (TOB-4).

Acceptance Criteria:
- A seats file outside the config home named by the override resolves a seat whose provider table lives in the config home's providers.toml (regression: the old code reused the override path as the providers path and refused unknown-provider).
- An unknown provider name in a resolved seat exits non-zero with a plain message.
- `tob onboard` writes a minimal providers.toml when none exists and never overwrites one; every seat of the fresh roster resolves.

Acceptance Criteria:
- `tob seat list` prints configured seats or a plain empty-state line.
- A seat naming an unknown harness exits non-zero with a plain message.
- No environment variable other than the seats-file override changes a resolved
  seat's binding (test).
- A seat resolves from the file `TOB_SEATS` names while its provider resolves
  from the config home and the override file holds no `[providers.*]` table;
  the same seat with a provider the config home does not declare refuses with
  a plain message (test).

## Removed

- (none)