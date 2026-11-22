---
spec: vault.spec.md
---

# Vault — testing

## Automated tests

There is **no dedicated XCTest suite** for the vault module today — `Tests/TobKitTests/` contains only `DashboardTests.swift`, `ImageModelsTests.swift`, and `OmlxTests.swift`. `Obsidian.swift` is covered indirectly by the CI compile steps (`.github/workflows/ci.yml` → "Build" / "Test").

Automated coverage of the module's REQ ids (`REQ-vault-1` … `REQ-vault-5`):

- REQ-vault-1 — **not covered** (no automated test for `ObsidianClient.listNotes`; no temp-vault fixtures).
- REQ-vault-2 — **not covered** (no automated test for `ObsidianClient.read`).
- REQ-vault-3 — **not covered** (no automated test for `ObsidianClient.appendEntry`).
- REQ-vault-4 — **not covered** (no automated test for `ObsidianClient.search`; the real-backend requirement is therefore untested).
- REQ-vault-5 — **not covered** (no automated check that an agent never passes a `people/…` path; enforcement is by contract and house rules).

## Manual QA

Short concrete flows, tied to the REQ ids:

- [ ] All flows use a scratch vault (temp dir or a copy of `~/Private/notes`); never mutate the real vault.
- [ ] `swift run tob notes list` → every `.md` note under the vault appears once, sorted, vault-relative; dotfiles and non-`.md` files absent (REQ-vault-1).
- [ ] `swift run tob notes list` with a missing vault dir → nothing, exit 0 (REQ-vault-1).
- [ ] `swift run tob notes read <existing>` → exact contents; `swift run tob notes read nope.md` → `note not found: nope.md`, exit 0 (REQ-vault-2).
- [ ] `swift run tob notes append scratch/Test "First" "Body"` → file created with one timestamped entry; second append keeps entry 1 intact (REQ-vault-3).
- [ ] `swift run tob context search <word>` → matching note with `…snippet…`; nonsense query → no-match line (REQ-vault-4).
- [ ] Case-insensitivity: `swift run tob context search "WORLD"` finds a note containing `world` (REQ-vault-4).
- [ ] `people/` rule: `rg -n "people/" Sources/ pi-extensions/ tools/` shows no agent tool targeting it (REQ-vault-5).

## Gaps

REQ ids with no automated or manual QA coverage yet:

- REQ-vault-1, REQ-vault-2, REQ-vault-3, REQ-vault-4 — no automated test (no temp-vault fixtures) and the manual flows above are checklist items not yet executed in this session.
- REQ-vault-5 — no automated check and no manual QA flow executed for the `people/` refusal behaviour (the rule is enforced by contract + house rules, not by a code path).
