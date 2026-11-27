# Context — tracka-leftovers-1

## Why

Leif's work plan (pi chat t14z, 2026-11-27) Track A item 5 names the
leftovers from the external review of main @ 919bea5: doctor's default root,
status's missing scan caps, install.sh's fixed /tmp path, stale Package.swift
and ci.yml comments. The PII sweep (Track A item 3) added the Hc.swift
comment path and the SSH URLs in DEVELOPERS.md.

## Decisions

- Doctor's default becomes the current directory (reviewer's suggestion;
  the hardcoded `~/Development/CorvidLabs/chough` default is Leif-machine
  knowledge a stranger's binary shouldn't carry).
- The scan contract (depth 4, 2000 entries, stderr truncation) becomes one
  shared rule stated once in REQ-core-10; status now uses the same numbers.
- Fixtures and the canonical spec example line `/Users/tob/.local/bin/hc`
  (REQ-core-11) stay: fixtures are test data; the spec line is a record and
  changing records needs Leif (listed in the report).

## Dead ends

- The interview requires affected_specs and affected_paths before approval;
  answering acceptance_criteria alone is not enough. Order: acceptance_
  criteria → affected_specs → affected_paths → public_contract →
  architecture_risk.
