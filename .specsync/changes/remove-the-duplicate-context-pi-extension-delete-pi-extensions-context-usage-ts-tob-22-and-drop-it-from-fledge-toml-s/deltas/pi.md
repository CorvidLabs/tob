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

A provider key SHALL be storable by a command (never only via argv), and a 401 SHALL
report a masked key so no secret reaches output (TOB-4).

Pi's `/context` command is supplied by the user-installed `pi-context-view`
package, which this module neither ships nor specs; the module ships no
`/context` or `/usage` extension and the absence of a `/context` requirement
is deliberate (TOB-22).
