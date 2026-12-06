# Requirements

## Modified

### REQ-core-25 (specs/core/requirements.md)

The onboard providers template SHALL write profiles the strict registry loader
accepts: every profile it writes carries base_url and api_key_ref.

Acceptance Criteria:
- Writing the onboard templates to a temp home loads through `ProviderRegistry.load` without error.
- Every seat of the onboard roster resolves against the loaded registry.
- An existing providers.toml is never overwritten.
