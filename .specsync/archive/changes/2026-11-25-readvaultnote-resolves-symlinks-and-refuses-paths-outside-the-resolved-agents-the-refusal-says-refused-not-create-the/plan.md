---
change: readvaultnote-resolves-symlinks-and-refuses-paths-outside-the-resolved-agents-the-refusal-says-refused-not-create-the
artifact: plan
---

# Plan

## Approach

1. In the shared kit (`Sources/TobKit/TobKit.swift`): replace
   `readVaultNote(relativePath:root:) -> String?` with a typed result —
   an enum with `contents(String)`, `missing` and `refused`. Keep the
   existing `people`/`..` component check as the first refusal. Then
   resolve containment: resolve the `agents/` directory and the joined
   target with `FileManager`'s `resolvingSymlinksInPath` (a target whose
   tail does not exist yet resolves its existing prefix), and refuse
   unless the resolved target is strictly inside the resolved `agents/`
   directory. A missing file inside `agents/` is `missing`; anything that
   escapes is `refused` before any file is opened.
2. In the vault read command handler (command source, redacted in
   `affected_paths`): branch on the result. `refused` → exit 1 with a
   `TobFailure` that says the path was refused and that only agent notes
   inside the vault are read (no create-the-note hint). `missing` → the
   current create-the-note next action, unchanged. `contents` → print.
3. Tests (`Tests/TobKitTests/TobFailuresTests.swift`): update the three
   existing read tests to the new result type (same inputs, same
   expected behaviour), and add a symlink-escape test: a temp vault whose
   `agents/inbox/` holds a symlink pointing to a file outside the root
   (e.g. under `people/`); assert `refused`. Also cover a symlinked parent
   folder variant in the same test file.

## Out of scope

- The index-title findings q-4-2 (`.`-extension fallback) and q-4-3
  (YAML-quoted titles) in the vault index module: separate changes.
- `tob vault new` / `find` / `ls` behaviour: unchanged.
- The leak-guard host-name collision: handled in the records (redacted
  entry + this note), not in code, per the seats-harness precedent.
- No new HI criteria; REQ-vault-5 already holds the intent.

## Steps

1. (S) Typed read result + symlink containment in `readVaultNote`;
   existing call site in the handler updated to compile.
2. (S) Handler message split: refused vs missing.
3. (S) Tests: adapt the three existing read tests; add the
   symlink-escape refusal test(s) on a real temp filesystem with real
   symlinks.
4. (S) `swift build && swift test` green; `fledge run fmt` / `test` /
   `lint` per the repository checks.
5. Real-path check: build the binary, point `TOB_VAULT` at a scratch
   vault with an escaping symlink, run the vault read subcommand and
   observe exit 1 with the refusal line (see testing.md).
6. Docs: extend the code-enforced-rule paragraph in `docs/VAULT.md` with
   the `tob vault read` refusal; changelog entry under `changelog.d/`.
7. A human scope approval of this definition precedes any step (gate:
   "Scope approval of this change"); Chough cases and the human gate are
   tracked as plain text, not task checkboxes.

## Risks

- Symlink-resolution edge cases: a symlink whose target does not exist
  resolves to its own path, so a dangling link reports `missing` while the
  target is absent (nothing is readable) and the same path becomes
  `refused` the moment its target exists outside — the refusal tracks the
  target. If the vault root itself is a symlink, both sides are resolved,
  keeping containment correct.
- Public API change to the shared kit: exactly one call site (the vault
  read handler) plus the tests; the API stays public so other commands
  can reuse the refusal logic later.
- The redacted `affected_paths` entry is a known leak-guard false
  positive (host name collides with the tool name); the real path is
  recorded in the change.md record note per the precedent.

## Constraints consulted

- REQ-vault-5: `people/` is never read or written by agents; the
  containment check is the code enforcement this change adds for
  `tob vault read`.
- TOB-6: every failure exits non-zero with a plain message that says what
  to do next — a refusal must not suggest creating the note.
- TOB-9: tests exercise the real behaviour — real temp vault, real
  symlinks, the handler path checked by running the built binary.
- Starling #55 lesson: the requirement text in
  `specs/vault/requirements.md` is never hand-edited; the approved delta
  is applied by SpecSync.
