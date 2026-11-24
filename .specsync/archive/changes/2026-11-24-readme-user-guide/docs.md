# Docs — readme-user-guide

This change IS the docs work: README.md becomes the user guide (install via
`fledge run install` or a plain `swift build -c release` + `install -m 755`,
setup per feature, everyday commands as `tob …`), developer material moves to
docs/DEVELOPERS.md and agent material to docs/AGENTS.md. Dropped from the
README: the dependency dogfood table (now in DEVELOPERS.md), the model-orchestra
detail blocks (summarized, linked to MODELS/OMLX/AGENTS), the Pi extension
internals (summarized, linked to AGENTS), and the project layout (DEVELOPERS.md).
