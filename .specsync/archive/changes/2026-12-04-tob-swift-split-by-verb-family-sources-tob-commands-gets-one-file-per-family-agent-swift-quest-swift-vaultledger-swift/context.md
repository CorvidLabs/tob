---
change: tob-swift-split-by-verb-family-sources-tob-commands-gets-one-file-per-family-agent-swift-quest-swift-vaultledger-swift
artifact: context
---

# Context

PR #75 landed the lint gate with five allowlisted breaches; this change kills
the largest (Tob.swift, 3,674 lines). The split is pure code motion so the
surface stays identical; REQ-ci-2's removable-entry warning will fire once the
entry is deleted and the file is small — the entry dies in the same change.
