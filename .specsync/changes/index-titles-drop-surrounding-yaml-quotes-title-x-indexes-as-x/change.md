---
id: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
state: verifying
type: feature
base_commit: f56ceba0a253588dc6e68e96f4d3349b9589f132
---

# Index titles drop surrounding YAML quotes: title: "X" indexes as X

## Intent

Index titles drop surrounding YAML quotes: title: "X" indexes as X

## Affected Canonical Specs

- `vault`

## Acceptance Criteria

- A note whose front matter is title: "X" (double-quoted) or title: 'X' (single-quoted) is listed in agents/index.md as X, without the surrounding quotes; unquoted titles index exactly as before; a new unit test covers quoted titles through the real frontMatterTitle function, and the existing VaultTests stay green.

## No-spec Rationale

Not applicable
