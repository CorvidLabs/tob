---
change: tob-swift-split-by-verb-family-sources-tob-commands-gets-one-file-per-family-agent-swift-quest-swift-vaultledger-swift
artifact: plan
---

# Plan

## Approach

Cut Tob.swift at the family boundaries (struct line ranges: Agent 1928-2875,
Quest 2876-3224, Vault 3225-3510, Ledger 3511-end, Image 1081-1565, Omlx
888-1080, Hc 1566-1785, Dashboard 1786-1927 — boundaries to be confirmed by the
worker's own read). Each family's structs + their helpers move verbatim into
Sources/tob/Commands/<Family>.swift with the same header imports Tob.swift
uses; shared private helpers referenced across families move to a
Commands/Shared.swift or stay in Tob.swift if the root still needs them.
TobKit imports and the allowlist entry update together.

## Out of scope

- Any behavior, wording, or flag change; refactors beyond the move.
- ComfyUI/Character/RuneParsers/RuneSession splits (later batches).
- Deleting other allowlist entries.

## Steps

1. Read Tob.swift fully; map every top-level declaration to its family.
2. Create the seven Commands/ files by verbatim extraction; adjust access
   levels only where file-privacy breaks; fix imports.
3. Delete the Tob.swift allowlist entry from tools/lint_limits.py.
4. swift build; diff --help output pre/post; full swift test twice; lint.
5. Record evidence; ship; PR.

## Risks

- A private helper shared across families silently breaks the build — the
  compiler catches it; resolution is to widen to internal, never to copy.
- ArgumentParser registration order in Tob's @SubCommandGroup could change
  help ordering — verify by diffing --help output.

## Constraints Consulted

- docs/DEVELOPERS.md ceilings (Leif: "Yes do it all", 2026-12-03).
- REQ-ci-2's allowlist rules (entries die as splits land).
- Leif's "Yes" (2026-12-04) starting the split batch.
