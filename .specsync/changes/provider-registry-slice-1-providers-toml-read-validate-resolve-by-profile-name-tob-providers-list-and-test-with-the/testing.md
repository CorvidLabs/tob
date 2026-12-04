---
change: provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the
artifact: testing
---

# Testing

- URLProtocol-fake tests: ok / unreachable / unauthenticated / missing model /
  redirect refused / timeout / keyless no-auth.
- Live: `tob providers test omlx` green; dead port fails ≤5s.
- lint exit 0 (new files under 800); swift test twice; both live legs.
