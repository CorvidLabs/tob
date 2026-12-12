---
id: the-dashboard-renders-a-party-card-each-seated-character-s-level-and-xp-toward-the-next-level-beside-every-model-s
state: verifying
type: feature
base_commit: 3d48254be58faad9d50627f577f61922dff067ca
---

# The dashboard renders a party card: each seated character's level and xp toward the next level beside every model's generation tok/s on the newest recorded day

## Intent

the dashboard renders a party card: each seated character's level and xp toward the next level beside every model's generation tok/s on the newest recorded day

## Affected Canonical Specs

- `dashboard`

## Acceptance Criteria

- With a seated roster and a usage history present, the rendered page carries one Party card after the Throughput card: one row per seated character carrying the character's name, a level badge and the xp total against the xp the next level needs, computed by the same CharacterCompute.state call the agent-status panel makes over the same scorecard, ledger and xp.toml sources; a per-model line carries that model's generation tok/s on the newest recorded day of the usage history (that day's summed tokens over that day's summed generation seconds, and an honest 0 when the model has no row that day or no generation seconds, never nan); the card is absent and the page still builds from <!doctype html> when the seats roster is empty or the usage history holds no readable row; the card adds no inline grid-template-columns style and the page's narrow-window rule still stacks the first row; no secret is printed and nothing is conveyed by color alone.

## No-spec Rationale

Not applicable
