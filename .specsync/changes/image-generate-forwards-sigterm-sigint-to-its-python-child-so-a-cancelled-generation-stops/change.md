---
id: image-generate-forwards-sigterm-sigint-to-its-python-child-so-a-cancelled-generation-stops
state: verifying
type: feature
base_commit: 4f2dfd76e7467ee80cf91269dd49c39b3c554d4c
---

# Image generate forwards SIGTERM/SIGINT to its Python child so a cancelled generation stops

## Intent

image generate forwards SIGTERM/SIGINT to its Python child so a cancelled generation stops

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- SIGTERM sent to a running 'tob image generate' (diffusers backend) reaches the Python child (the child observes the signal and stops) and tob exits non-zero (128+signum); SIGINT is forwarded the same way (130); a generation that finishes normally is unaffected (exit 0, image saved); when the child exits on its own with non-zero, the current behaviour (plain line + same non-zero exit) is unchanged. A unit test exercises the forwarder with a fake child process and a real signal, and a real-path test runs the built tob binary with a fake image-gen script under TOB_WORKSPACE and signals it.

## No-spec Rationale

Not applicable
