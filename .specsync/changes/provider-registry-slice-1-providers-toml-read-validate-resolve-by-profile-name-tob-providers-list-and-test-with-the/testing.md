---
change: provider-registry-slice-1-providers-toml-read-validate-resolve-by-profile-name-tob-providers-list-and-test-with-the
artifact: testing
---

# Testing

- URLProtocol-fake tests: ok / unreachable / unauthenticated / missing model /
  redirect refused / timeout / keyless no-auth.
- Live: `tob providers test omlx` green; dead port fails ≤5s.
- lint exit 0 (new files under 800); swift test twice; both live legs.

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-50 | URLProtocol-fake suite 28/0 (added: duplicate profile refusal, duplicate model table refusal, missing model fields refusal, both probes carry the pinned 5s timeout, cross-origin 3xx reports the refusal) (parse/validate/resolve, probe rules incl. redirect-guard and keyless no-auth); swift test 507/0 twice; lint exit 0; live: providers list renders, test omlx green (ok, 1 model available), dead port fails fast with a plain message; the /health pre-probe bug was wire-captured and fixed to request root/health. |
