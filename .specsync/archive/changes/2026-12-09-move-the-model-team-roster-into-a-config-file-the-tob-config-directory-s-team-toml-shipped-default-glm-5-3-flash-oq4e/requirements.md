---
change: move-the-model-team-roster-into-a-config-file-the-tob-config-directory-s-team-toml-shipped-default-glm-5-3-flash-oq4e
artifact: requirements
---

# Requirements

- The model-team roster SHALL live in the tob config directory's team.toml;
  product code SHALL NOT hardcode seat rows. A missing file SHALL render the
  shipped default team. A row naming a model the local server does not serve
  SHALL be rendered as unseated, not silently dropped.
- `tob onboard` SHALL write the default team.toml on a fresh machine and
  SHALL NOT embed a hardcoded seat roster in its binary template.
