# 2026-11-26 — vault boundary fixes (Fable round-4 items 5, 4, 8, 6)

`vault read` and `vault index` now enforce the same `agents/` boundary:

- **index skips symlinks and non-regular files** — `indexEntries` lists
  regular files only, so a planted `agents/inbox/x.md ->
  ../../people/leif/n.md` no longer leaks the people-note's title into
  `agents/index.md` (previously the index listed the symlink and read
  its target).
- **read re-checks containment before the open** — the resolve-and-
  contain decision is made twice: before the existence check (as before)
  and again at the last instant before opening, so a symlink whose
  outside target materializes between the two is refused, not followed
  (TOCTOU narrowing; the check-then-open is still not atomic — see the
  docs).
- **Boundary documented** — `docs/VAULT.md` now states that the
  `agents/` refusal is a path-level policy gate on a single-user Mac:
  symlinks are caught, hardlinks pass by design (path checks cannot
  detect them), and the read's check-then-open is not atomic.
- Hygiene: `TobFailuresTests.swift` gets its trailing newline.

Covered by the planted-escaping-symlink index test (red before: the
outside title in the index), the containment-decision unit tests, the
dangling→materialized read test, and a real-path run of the built CLI.
