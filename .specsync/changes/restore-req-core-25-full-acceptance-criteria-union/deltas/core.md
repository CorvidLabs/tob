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
- `tob seat list` prints configured seats or a plain empty-state line.
- A seat naming an unknown harness exits non-zero with a plain message.
- No environment variable other than the seats-file override changes a resolved seat's binding (test).
- A seats file outside the config home named by the override resolves a seat whose provider table lives in the config home's providers.toml; the same seat with a provider the config home does not declare refuses with a plain message (test).
- An unknown provider name in a resolved seat exits non-zero with a plain message.
- Writing the onboard templates to a temp home loads through the strict `ProviderRegistry.load` without error, and every seat of the onboard roster resolves against it.
- `tob onboard` writes a minimal providers.toml when none exists and never overwrites an existing one.
