---
change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
artifact: plan
---

# Plan

## Approach

1. Write the `pi` delta (`deltas/pi.md`): remove REQ-pi-7; modify the intro
   section and the Constraints install-path bullet so the spec no longer names
   `context-usage.ts` and notes that `/context` is supplied by the external
   `pi-context-view` package (TOB-22).
2. After approval, apply the delta to the canonical specs, then do the build
   work:
   - delete `pi-extensions/context-usage.ts`;
   - edit `fledge.toml`'s install task to copy only `tob.ts` and
     `omlx-status.ts`;
   - drop `pi-extensions/context-usage.ts` from the `files:` frontmatter of
     `specs/pi/pi.spec.md` (deltas cannot edit frontmatter; this is declared
     build work on `specs/pi/`);
   - update `specs/pi/testing.md` rows that name REQ-pi-7 / context-usage.
3. Verify: `specsync check --spec pi`, `fledge run test-pi` (unchanged, must
   stay green), and `rg context-usage` over the repo returning only
   CHANGELOG history and this change's records.

## Out of scope

- Nothing in `pi-context-view` (third-party package, user-level install).
- CHANGELOG.md history entries (they describe past releases truthfully).
- The `/usage` alias: it dies with the file; `pi-context-view` does not need a
  replacement and Leif chose removal over migration.

## Steps

1. Author `deltas/pi.md` and fill the artifacts (this package).
2. Approve the definition (Leif's typed yes, recorded through Chough).
3. Apply the delta to `specs/pi/requirements.md` and `specs/pi/testing.md`.
4. Delete `pi-extensions/context-usage.ts`; edit `fledge.toml`; drop the file
   from `specs/pi/pi.spec.md` frontmatter.
5. Run the verification commands; commit; ship.

## Risks

- Low. Pure deletion plus a one-line task edit; no Swift code or automated
  tests reference the file (`tob.test.ts` covers `tob.ts` only).
- The user's machine already had the installed copy removed; a fresh
  `fledge run install` on another machine simply no longer installs it.

## Constraints consulted

- `specs/pi/requirements.md` — REQ-pi-7 (the contract being removed), the
  intro paragraph and the install-path constraint (both modified by the delta).
- `specs/pi/testing.md` — the REQ-pi-7 coverage rows and manual-QA checkbox
  that name the deleted file.
- `specs/pi/pi.spec.md` — the `files:` frontmatter listing
  `pi-extensions/context-usage.ts` (build work; deltas cannot edit
  frontmatter).
- `fledge.toml` — the `[tasks.install]` copy line naming the three extensions.
- `hi/tob.md` — TOB-22, the captured intent this change satisfies.
