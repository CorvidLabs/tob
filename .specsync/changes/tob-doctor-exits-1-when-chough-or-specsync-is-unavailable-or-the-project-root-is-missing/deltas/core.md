# Delta — core

QUEST q-6 subquest q-6-2. `tob doctor` must fail loudly (TOB-6) when a
binary is unavailable or the root is missing, instead of annotating the
problem and exiting 0.

## Modified

### REQUIREMENT REQ-core-5

`tob doctor` SHALL run `chough status` and `specsync check` for one project
root and print a combined report. The root defaults to the CorvidLabs
chough project (`~/Development/CorvidLabs/chough`); `-r/--root` overrides
it. When the root does not exist the command SHALL fail fast: exit 1 with a
plain one-line message naming the missing root, before any child process is
launched. When the `chough` or `specsync` binary cannot be launched the
existing annotation (`(chough unavailable: …)`, `(specsync unavailable: …)`)
SHALL be kept, a failure SHALL be recorded per missing binary, its `✗` line
printed like any other failure, and the command SHALL exit 1. When the root
exists and both binaries launch, the report completes as before: `specsync
check` stdout is printed verbatim (its stderr goes to the terminal's
stderr), the command exits 0 when both children succeed — printing `═══
doctor complete ═══` — and exits 1 when a child reports failure. Satisfies
TOB-1, TOB-2 and TOB-6.

Acceptance Criteria:
- Header `═══ Tob doctor — <root name> ═══`, then `— chough status —` and
  `— specsync check —` sections.
- Missing root: exit 1, one plain line naming the root, no child launched.
- Unavailable binary: the existing annotation plus a `✗` failure line, exit
  1, and no `═══ doctor complete ═══`.
- Success: exit 0 and `═══ doctor complete ═══`; child-reported failure:
  exit 1 (both pinned by tests).

## Added

(none)
