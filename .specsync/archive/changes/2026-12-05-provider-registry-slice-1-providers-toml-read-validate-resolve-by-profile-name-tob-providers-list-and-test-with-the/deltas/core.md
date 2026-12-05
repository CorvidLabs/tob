---
change: provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the
module: core
---

# Delta — core

## Added

### REQUIREMENT REQ-core-50
Tob SHALL provide the provider-registry slice 1 per docs/DESIGN-provider-layer.md
§12 (council round 2026-12-04): `ProviderRegistry` reads and validates
`~/.config/tob/providers.toml` (name/table-key agreement, duplicate refusal,
unknown-key refusal, origin-namespaced key-ref check, http(s) scheme with
plain-http only for loopback) and resolves profiles by explicit name only; the
CLI adds `tob providers list` (read-only over the config, never the Keychain)
and `tob providers test <name>` (probe per §6 with the council rules: 5-second
connect+read timeout, cross-origin redirects refused so a credential never
reaches another origin, the `/health` pre-probe only for the built-in omlx
profile, keyless profiles send no Authorization header, ok = 2xx plus every
profile model id present in the /models response, 401 bodies never printed).
The slice is additive: the shared Pi registry, `tob omlx status`, and all
Herdr templates stay authoritative and unchanged. Missing config, unknown
profile, unresolvable key ref, probe failure — every failure is a plain
message and non-zero exit (TOB-6). A missing or unparseable providers.toml is
never a silent built-in fallback.

#### Acceptance Criteria

- `tob providers list` on a valid providers.toml prints profiles with base
  URLs, key refs and model counts; `--json` shape stable; exit 0.
- `tob providers test omlx` against the live oMLX server exits 0 and reports
  reachability + model availability; against a dead port it fails in ≤ ~5s
  with a plain message and exit 1 (never hangs).
- Validation refusals are loud: unknown key, duplicate name, name/table-key
  mismatch, non-origin-namespaced ref, remote plain-http — each a plain
  message naming the problem, exit non-zero.
- A keyless profile probes with no Authorization header; a configured profile
  probes with its resolved key, never printed.
- URLProtocol-fake tests cover: ok, unreachable, unauthenticated, missing
  model id, cross-origin redirect refused, 5s timeout path, keyless no-auth;
  full swift test 0 failures; both live legs stay green.

## Modified

None.

## Removed

None.
