---
id: adopt-chough-0-6-3
state: implementing
type: operations
base_commit: 32a16d93da6158e42178909779296fe96a91f20d
---

# Adopt chough 0.6.3

## Intent

adopt chough 0.6.3

## Affected Canonical Specs

- None

## Acceptance Criteria

- chough skill status reports the installed bundle current for the openai and claude hosts; specsync check passes for all 7 module specs with SDD enabled; .specsync/sdd.json lists .chough/sessions/, .chough/archive/ and .chough/bugs/ in verification_ignored_paths; chough next reads native SpecSync state for session ship-010 with no refusal

## No-spec Rationale

Adoption installs the workflow skill, SpecSync SDD policy and Chough records only; the seven module contracts stay as the new baseline and no requirement text changes
