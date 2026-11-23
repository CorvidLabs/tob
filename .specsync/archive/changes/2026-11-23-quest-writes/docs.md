---
change: quest-writes
artifact: docs
---

# Docs

- `docs/QUEST.md` — add `tob quest block <id> <reason>` and `tob quest loop <id> --json`
  to the Running/Loop lists; note that writes are atomic and multi-file operations take
  an exclusive lock, so concurrent agents cannot lose writes.
- `CHANGELOG.md` — new section entry (Changed/Added) for 0.3.1 follow-up or next
  release: concurrent-safe quest writes, `block`, side-quest subs, `loop --json`.
- `changelog.d/2026-11-23-quest-writes.md` — fragment describing the same.
- No README change (quest commands are not in README's headline feature list).