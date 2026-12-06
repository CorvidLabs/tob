tob harness run and tob seat show now honor the TOB_SEATS file override on the
resolve path, and the providers registry always resolves from the config home
(TOB_CONFIG_HOME) instead of reusing the seats override as its path. `tob
onboard` writes a minimal providers.toml (never overwriting one), so a fresh
install's roster is harness-run-capable out of the box.
