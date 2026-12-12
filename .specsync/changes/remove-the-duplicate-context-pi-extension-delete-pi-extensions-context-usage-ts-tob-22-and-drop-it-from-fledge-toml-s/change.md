---
id: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
state: implementing
type: feature
base_commit: 8ba5024e95629b310e74fc037b786bf711651621
---

# Remove the duplicate /context pi extension: delete pi-extensions/context-usage.ts (TOB-22) and drop it from fledge.toml's install task so pi-context-view is the single /context provider

## Intent

remove the duplicate /context pi extension: delete pi-extensions/context-usage.ts (TOB-22) and drop it from fledge.toml's install task so pi-context-view is the single /context provider

## Affected Canonical Specs

- `pi`

## Acceptance Criteria

- After the change: pi-extensions/context-usage.ts no longer exists in the repo; fledge.toml's install task copies only tob.ts and omlx-status.ts into the Pi extensions directory; specs/pi no longer contains REQ-pi-7 or references context-usage.ts (frontmatter files list included); the only /context in Pi comes from the pi-context-view package.

## No-spec Rationale

Not applicable
