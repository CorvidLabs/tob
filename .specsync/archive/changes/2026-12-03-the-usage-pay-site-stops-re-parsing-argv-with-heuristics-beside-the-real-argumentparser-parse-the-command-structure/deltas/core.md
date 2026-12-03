# Delta — core

Fable's round-5 product review (2026-11-30) found the usage pay site derives
the work item by re-parsing argv with hand-rolled flag-skipping heuristics
beside the real ArgumentParser parse (Tob.swift:126 region): a boolean flag
treated as value-taking shifts the derived target, so `tob agent --json
status` and `tob agent status --json` can key different work items. Leif
approved the definition 2026-11-30 ("I approve both of those").

## Modified

### REQUIREMENT REQ-core-41

Tob SHALL pay agent characters for correct tob usage (XP source 5, Leif's
2026-11-28 interview): a tob command that WRITES and exits 0 SHALL record one
witnessed usage ledger row for the character named by the `--as <seat>` root
flag or the `TOB_AS` environment variable, valued 2 XP; read-only commands
(status, list, help, verify and their kin) SHALL never pay; an invocation
without `--as`/`TOB_AS` (a human, or an unnamed agent) SHALL earn nothing and
record nothing; a name that does not match a configured character SHALL run
the command normally and refuse the XP honestly. Tob SHALL award one usage row
per (beneficiary, kind=usage, work item) where the work item keys the verb and
its target (`usage:<verb>:<target>`); the verb and target SHALL be derived
from the parsed ArgumentParser command structure at the paying entry point —
never from re-scanning argv or string heuristics — so boolean and value-taking
flags in any position cannot change the keyed work item; and repeating the
same write pays once. Tob SHALL record usage beyond 20 paid rows per
character per UTC day as honest 0-XP capped rows plainly marked in the panel
and `tob ledger list`. XP SHALL stay display-only.

Acceptance Criteria:
- `tob --as flint quest log q-20 "line"` records one witnessed usage row for
  flint, work item `usage:quest-log:q-20`, award 2.
- A read (`tob --as flint agent status`, `tob --as flint quest list`) records
  nothing.
- No `--as`/`TOB_AS` records nothing (human invocations stay invisible).
- `TOB_AS=qwen38 tob quest done q-3-1` pays qwen38 once; a second identical
  paid write is deduped (same work item), a distinct target pays again.
- Flag position cannot change the key: with `--as` set, boolean flags before
  or after the target (e.g. `agent --json status` vs `agent status --json`)
  key the SAME work item; unit tests cover flag-before-target,
  flag-after-target and boolean positions across agent/image/omlx verbs.
- Row 21 in a UTC day records 0 XP, marked capped; the panel and
  `tob ledger list` distinguish capped rows.
- `--as nobody` (unconfigured name) runs the command and refuses the XP with
  an honest stderr line.
- The award stays fixed in the binary; XP never affects command behavior.
