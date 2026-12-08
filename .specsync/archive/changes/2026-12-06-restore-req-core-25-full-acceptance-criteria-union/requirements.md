# Requirements

## Modified

### REQ-core-25 (specs/core/requirements.md)

The requirement text stays as shipped. The Acceptance Criteria block is
restored to the union of every approved criterion for this requirement: the
seat-list and unknown-harness lines from main, the TOB_SEATS override
regression and unknown-provider lines from the seat-env change, and the
onboard-template lines from the providers-template change — merged, deduped,
no new criteria.

Acceptance Criteria:
- `tob seat list` prints configured seats or a plain empty-state line.
- A seat naming an unknown harness exits non-zero with a plain message.
- No environment variable other than the seats-file override changes a resolved seat's binding (test).
- A seats file outside the config home named by the override resolves a seat whose provider table lives in the config home's providers.toml; the same seat with a provider the config home does not declare refuses with a plain message (test).
- An unknown provider name in a resolved seat exits non-zero with a plain message.
- Writing the onboard templates to a temp home loads through the strict `ProviderRegistry.load` without error, and every seat of the onboard roster resolves against it.
- `tob onboard` writes a minimal providers.toml when none exists and never overwrites an existing one.
