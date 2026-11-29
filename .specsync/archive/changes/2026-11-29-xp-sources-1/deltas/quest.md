---
change: xp-sources-1
module: quest
---

# Deltas — quest

## Modified

### SPEC SECTION Invariants

1. Every write of a quest record is atomic (write to temp file, then rename over the target).
2. Every operation that touches more than one record file holds an exclusive lock on
   `<TOB_QUESTS>/.lock` for the operation's duration; single-file reads stay lock-free.
3. A quest is a pointer record, not a second ledger: it keeps the quest's own state and never
   a copy of an agent's context.
4. The quest store has zero built-in worker names: `Quest.isValidWorker` and the
   `invalidWorker` error (which accepted only `qwen`, `flint`, or `none`) are removed;
   a subquest worker is any configured seat name from the one seats config
   (`~/.config/tob/tob.toml`, `TOB_SEATS` override), and `tob agent <name> do quest <id>`
   resolves the assigned worker onto that seat, refusing an unknown seat with a plain
   message naming the seats file.
5. Quest and subquest completion never awards XP on its own: a completion pays only when
   tob witnessed that seat's settled turn on that quest (the witnessed-turn rule); a bare
   done records a 0-XP unwitnessed row through the ledger's tob-only writer.
