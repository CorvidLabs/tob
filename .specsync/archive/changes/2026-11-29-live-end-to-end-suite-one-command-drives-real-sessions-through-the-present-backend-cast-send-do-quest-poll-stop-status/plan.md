# Plan — live-suite-1

## Approach
One shell entry `scripts/live-suite.sh` drives the REAL tob binary through the
full loop with the run's own config; a temp root keeps the real machine data
untouched; each step prints PASS/FAIL and the script exits non-zero naming the
first failing step.

## Out of scope
The rune backend (item 2) — the suite is backend-agnostic by reading the run
config's harness, but rune support itself is a separate change. No product-code
changes except where a step exposes a missing flag; those become follow-ups.

## Steps
Worker: write the suite script (env overrides, run-tag, steps cast/send/
do-quest/poll/stop/status/verify), the sentinel untouched-test, README docs;
then the orchestrator runs it live on the real machine as acceptance evidence.

## Risks
Live steps are timing-sensitive (still-starting retries, settle turns) — reuse
the proven retry/wait paths already in the harness; a flaky step fails loudly
with its output captured for diagnosis, never silently retried into green.

## Constraints consulted
Leif's 9/10 plan item 1 (built before the features it tests; safe on the real
machine; one command; only touches sessions it started); approved definition.
