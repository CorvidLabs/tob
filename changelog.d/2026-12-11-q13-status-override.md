# Changelog — tob agent status: the empty-roster pointer names the seats path actually resolved

- **Fixed**: with the roster empty and `TOB_SEATS` (or `TOB_CONFIG_HOME`)
  overriding the seats path, `tob agent status` printed the hardcoded default
  path (`~/.config/tob/tob.toml`) in its empty-roster message while the roster
  load had actually read the overridden file (dogfood Finding 1, 2026-12-11,
  MINOR). The message now names the path the roster load resolved — the same
  resolution `tob daemon status` already used — so the pointer always sends the
  operator to the file tob really consulted. Pinned by two real-path tests
  (TOB_SEATS override, TOB_CONFIG_HOME override); with no override the default
  path is named exactly as before (REQ-core-27).
