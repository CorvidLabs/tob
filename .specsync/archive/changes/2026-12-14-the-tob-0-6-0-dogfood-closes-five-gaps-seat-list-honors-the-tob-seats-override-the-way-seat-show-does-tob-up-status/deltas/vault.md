## Modified

### REQUIREMENT REQ-vault-7

`tob vault init` SHALL create the root, the `agents/` folder set, `people/`, and a
root `README.md` that documents the layout and the `people/` rule. It SHALL print one
`created <path>` line per created path, sorted; it SHALL be idempotent — a second run
creates nothing and prints `nothing to create: <root> already holds the vault layout`
— and SHALL never overwrite existing content. It SHALL initialize `agents/` as a git
repository (`git init` when `agents/.git` is absent) so the layout's documented
contract — `agents/` is its own git repo and `tob vault sync` commits there — holds
for a fresh vault; the initialization is not one of the printed created paths, never
re-runs on an `agents/` that already holds a repository, and never overwrites existing
content (dogfood q-21-3, 2026-12-14: a vault from `tob vault init` could not
`tob vault sync` because init did not git init).

Acceptance Criteria:

- On a fresh root, every printed path exists afterwards.
- A second `init` prints the nothing-to-create line and changes no file.
- On a fresh root, `agents/` is a git repository afterwards and `tob vault sync`
  commits inside it; an `agents/` that already holds a repository is never
  re-initialized.
- Satisfies TOB-2, TOB-6.

#### Source

Quest q-21-3 (tob 0.6.0 scratch-HOME dogfood, 2026-12-14): `tob vault init` did not
git init, and `tob vault sync` exited 1 with `fatal: not a git repository`. The vault
spec already documents `agents/` as its own git repo; this delta makes init realize
that contract for a fresh vault. Criteria TOB-6, TOB-8 (hi/tob.md).
