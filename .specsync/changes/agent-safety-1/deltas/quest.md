---
change: agent-safety-1
module: quest
---

# Deltas — quest

## Modified

### SPEC SECTION Acceptance Criteria

The quest store has zero built-in worker names: `Quest.isValidWorker` and the
`invalidWorker` error (which accepted only `qwen`, `flint`, or `none`) are removed;
a subquest worker is any configured seat name from the one seats config
(`~/.config/tob/tob.toml`, `TOB_SEATS` override), and `tob agent <name> do quest <id>`
resolves the assigned worker onto that seat, refusing an unknown seat with a plain
message naming the seats file.

Acceptance Criteria:
- A subquest may carry any configured seat name as its worker; `qwen`/`flint`/`none`
  are no longer special-cased and a seat that is not configured refuses naming
  `~/.config/tob/tob.toml`.
- `Quest.isValidWorker` and `QuestError.invalidWorker` no longer exist.
