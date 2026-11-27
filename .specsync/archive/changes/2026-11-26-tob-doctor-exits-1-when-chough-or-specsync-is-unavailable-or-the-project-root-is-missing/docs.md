---
change: tob-doctor-exits-1-when-chough-or-specsync-is-unavailable-or-the-project-root-is-missing
artifact: docs
---

# Docs

- `tob doctor --help` abstract: unchanged (still accurate).
- README: if it documents doctor's exit behaviour, one line: doctor now
  exits 1 when a binary is unavailable or the root is missing. Check,
  update only if present.
- Changelog: `changelog.d/2026-11-25-<change-id>.md` — "doctor exits 1 when
  chough/specsync is unavailable or the project root is missing (was:
  annotated and exit 0)".
