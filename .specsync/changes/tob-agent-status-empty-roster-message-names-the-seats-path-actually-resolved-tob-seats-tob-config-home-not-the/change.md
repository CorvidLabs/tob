---
id: tob-agent-status-empty-roster-message-names-the-seats-path-actually-resolved-tob-seats-tob-config-home-not-the
state: verifying
type: bug_fix
base_commit: 7d58d0cd90c5bf03856e5572997790ecc8abdcfb
---

# Tob agent status empty-roster message names the seats path actually resolved (TOB_SEATS/TOB_CONFIG_HOME), not the hardcoded default

## Intent

tob agent status empty-roster message names the seats path actually resolved (TOB_SEATS/TOB_CONFIG_HOME), not the hardcoded default

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- With TOB_SEATS pointing at an empty or missing roster file, 'tob agent status' exits 0 and its empty-roster message names the override path actually consulted, not the hardcoded default; TOB_CONFIG_HOME moves the named default directory the same way; with no override the message names the documented default seats file (tob.toml under the tob config home) exactly as before. Pinned by a real-path test through the real command handler (CharacterTests), plus the existing empty-HOME pin still passing.

## No-spec Rationale

Not applicable
