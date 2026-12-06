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
`TOB_CONFIG_HOME`, and never from the seats-file override. The provider
profiles the onboard run writes SHALL carry `base_url` and `api_key_ref` so the
strict registry loader accepts them. Unknown seat, harness or provider names
SHALL exit non-zero with a plain message naming the problem (TOB-2, TOB-6).
Seats reference provider profiles by name only; no key material is read in this
slice (TOB-4).

Acceptance Criteria:
- Writing the onboard templates to a temp home loads through the strict `ProviderRegistry.load` without error.
- Every seat of the onboard roster resolves against the loaded registry.
- An existing providers.toml is never overwritten.
