---
change: move-the-model-team-roster-into-a-config-file-the-tob-config-directory-s-team-toml-shipped-default-glm-5-3-flash-oq4e
module: quest
---

# Delta — quest

## Added

### REQUIREMENT REQ-quest-1

Quest subquest help text and doc comments SHALL name the subquest worker as
a seats-config seat name (for example `qwen | bonsai | none`), never a
retired seat. This is a documentation-wording contract: `tob quest sub`'s
behavior (the worker value is stored verbatim) is unchanged.

**Acceptance Criteria:**

1. `tob quest sub --help` shows the seats-config wording; no retired seat
   name (`flint`) appears in quest help text or doc comments.
