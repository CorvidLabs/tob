---
id: rune-backend-shalls-agent-verbs-default-timeout-kill
state: verifying
type: feature
base_commit: 0832d05b81eb983dc2b1bcf8f3e94f3836cf57d6
---

# Rune-backend-shalls-agent-verbs-default-timeout-kill

## Intent

rune-backend-shalls-agent-verbs-default-timeout-kill

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- REQ-core-42 remaining SHALLs close: tob agent send/stop/status/do resolve through the rune backend when a seat binds rune or rune-shell; the rune backend is the default when no Herdr install is present (tob agent <name> status works, no hard failure); the rune wait honors --timeout (default 120s, never longer than requested); kill is idempotent (second kill on a reaped session is a no-op success); the live e2e suite has a rune leg (backend named by run configuration); README documents the rune backend. Full swift test green (458+new, 0 failures).

## No-spec Rationale

Not applicable
