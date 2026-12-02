---
id: the-usage-pay-site-stops-re-parsing-argv-with-heuristics-beside-the-real-argumentparser-parse-the-command-structure
state: verifying
type: bug_fix
base_commit: 6df2330f9198f802c766157bf9cd7a58f3985715
---

# The usage pay site stops re-parsing argv with heuristics beside the real ArgumentParser: parse the command structure once at the entry points and pass the parsed verb and target into the pay site so boolean flags can never mis-key the work item (fable round-5 MEDIUM finding Tob.swift:126)

## Intent

the usage pay site stops re-parsing argv with heuristics beside the real ArgumentParser: parse the command structure once at the entry points and pass the parsed verb and target into the pay site so boolean flags can never mis-key the work item (fable round-5 MEDIUM finding Tob.swift:126)

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- every tob entry point that pays usage XP derives the verb and target from the parsed ArgumentParser command structure, never from argv string scanning; a boolean flag in any position can no longer change which work item a usage row keys; unit tests cover flag-before-target, flag-after-target, and boolean-flag positions for agent/image/omlx verbs; the existing 384-test suite stays green

## No-spec Rationale

Not applicable
