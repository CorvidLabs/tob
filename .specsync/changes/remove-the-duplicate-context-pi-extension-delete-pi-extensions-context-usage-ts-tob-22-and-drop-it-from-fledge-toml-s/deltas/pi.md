# Delta — pi

Remove the duplicate `/context` extension (TOB-22): `pi-context-view`, the
user-level Pi package, is the single `/context` provider; the in-repo
`context-usage.ts` goes away.

Rebased onto the current canonical `specs/pi/requirements.md` (REQ-pi-7 text
unchanged from base; no parallel change touched this module).

## Removed

### REQUIREMENT REQ-pi-7

The `/context` and `/usage` requirement is removed together with its
implementation, `pi-extensions/context-usage.ts`. Two extensions registered
the same `/context` command in Pi; Leif chose to keep the third-party
`pi-context-view` package and remove the in-repo duplicate. The `/usage`
alias dies with the file and is not replaced.

### Acceptance Criteria

- AC1: `pi-extensions/context-usage.ts` does not exist in the repository, and
  `fledge.toml`'s install task copies only `tob.ts` and `omlx-status.ts` into
  the Pi extensions directory.
- AC2: `specs/pi` contains no REQ-pi-7 and no reference to `context-usage.ts`
  (including the `pi.spec.md` files list and the testing coverage rows).
- AC3: the only `/context` in Pi comes from the `pi-context-view` package,
  which this repo neither ships nor specs.

### Source

TOB-22 (`hi/tob.md`): Leif, pi chat
01a26b24-6dd6-7127-b93d-44bd585ad0a8 message 28, 2026-12-12, "yes let's
remove mine" — recorded through `chough change approve` with his words and
citation.

## Modified

### SPEC SECTION Public API

Pi's `/context` command is supplied by the user-installed `pi-context-view`
package, which this module neither ships nor specs; the module ships no
`/context` or `/usage` extension and the absence of a `/context` requirement
is deliberate (TOB-22).

The rest of the prose that names `context-usage.ts` (the requirements intro
paragraph and the install-path constraint in `specs/pi/requirements.md`) is
updated as declared build work on `specs/pi/`, alongside the frontmatter —
deltas cannot reach it.

Build work on `specs/pi/` (declared affected paths, same pattern as the
2026-11-22 tob-vault change):

- `specs/pi/requirements.md` intro: drop `context-usage.ts` from the extension
  list; add one sentence that Pi's `/context` comes from the user-installed
  `pi-context-view` package, which this module neither ships nor specs
  (TOB-22) — the absence is deliberate.
- `specs/pi/requirements.md` Constraints, install-path bullet: the live
  extensions are `tob.ts` and `omlx-status.ts` only.
- `specs/pi/testing.md`: drop the REQ-pi-7 coverage row, the `/context`
  manual-QA checkbox, and the REQ-pi-7 gap entry; the coverage range becomes
  `REQ-pi-1` … `REQ-pi-6`.
