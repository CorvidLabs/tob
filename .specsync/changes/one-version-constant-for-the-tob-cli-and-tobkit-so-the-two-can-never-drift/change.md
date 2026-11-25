---
id: one-version-constant-for-the-tob-cli-and-tobkit-so-the-two-can-never-drift
state: verifying
type: feature
base_commit: ac9531443d6f44a05a87b5b08ccda86ec58ddf75
---

# One version constant for the tob CLI and TobKit, so the two can never drift

## Intent

One version constant for the tob CLI and TobKit, so the two can never drift

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- A single shared constant holds the version: 'TobKit.version' (public static) is the one source; the CLI's CommandConfiguration version, the instance 'TobKit().version', and 'tob env' output all read it. The test asserts Tob.configuration.version == TobKit().version == TobKit.version and pins the current value 0.3.1 (the test cannot compile before the shared constant exists, so it fails without the change). 'tob --version' still prints 0.3.1; 'tob env' still prints 'v0.3.1'.

## No-spec Rationale

Not applicable
