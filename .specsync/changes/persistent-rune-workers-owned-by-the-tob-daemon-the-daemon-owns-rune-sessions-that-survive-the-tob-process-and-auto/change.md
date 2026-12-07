---
id: persistent-rune-workers-owned-by-the-tob-daemon-the-daemon-owns-rune-sessions-that-survive-the-tob-process-and-auto
state: verifying
type: feature
base_commit: 6a9a517945db44cd059c8bf8129b3c2800574c37
---

# Persistent rune workers owned by the tob daemon: the daemon owns rune sessions that survive the tob process and auto-starts on demand; rune launches deliver the seat template body as the agent first message (closing the gap the bench checker found: herdr prepends the body, rune execd only the runtime argv); tob agent status shows the unified party view with rune and herdr seats, name, backend, state and per-session tok/s from PiSessionUsageSampler. Herdr Core stays first-class; hc untouched.

## Intent

Persistent rune workers owned by the tob daemon: the daemon owns rune sessions that survive the tob process and auto-starts on demand; rune launches deliver the seat template body as the agent first message (closing the gap the bench checker found: herdr prepends the body, rune execd only the runtime argv); tob agent status shows the unified party view with rune and herdr seats, name, backend, state and per-session tok/s from PiSessionUsageSampler. Herdr Core stays first-class; hc untouched.

## Affected Canonical Specs

- `core`
- `daemon`
- `dashboard`
- `omlx`
- `quest`
- `vault`
- `image`

## Acceptance Criteria

- 1. A rune seat launched through the tob daemon keeps working after the launching tob process exits, and tob agent status lists it with its state. 2. The daemon auto-starts on demand: a tob command that needs the daemon starts it idempotently if it is not running (a second start is a no-op, not an error). 3. tob agent status shows one row per live seat across both backends with: name, backend (rune or herdr), state, and per-session tok/s from PiSessionUsageSampler; herdr rows come from hc, rune rows from the daemon-owned rune sessions. 4. A rune seat launched with a template delivers that template body as the agent's first message (the same behavior herdr's dispatch has); a unit or integration test pins it. 5. The real seats config is not modified by this change; hc behavior is unchanged. 6. Tests cover the daemon session lifecycle (spawn, status after caller exit, stop) and the unified status aggregation with fake backends.

## No-spec Rationale

Not applicable
