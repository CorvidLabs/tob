# Requirements

## Modified

### REQ-core-25 (specs/core/requirements.md)

Seats resolve by explicit binding only. The `TOB_SEATS` file override names
the roster and reaches every resolver — `tob harness run` and `tob seat show`
included. The providers file always resolves from the config home (which
follows `TOB_CONFIG_HOME`), never from the seats-file override. Unknown seat,
harness or provider names refuse with a plain message and a non-zero exit.

Acceptance Criteria:
- A seats file outside the config home, named by the override, resolves a seat whose provider table lives in the config home's `providers.toml` (regression: the old code reused the override path as the providers path and refused unknown-provider).
- An unknown provider name in a resolved seat exits non-zero with a plain message naming it.
- `tob onboard` writes a minimal `providers.toml` when none exists, never overwrites one, and every seat of the fresh roster resolves.
