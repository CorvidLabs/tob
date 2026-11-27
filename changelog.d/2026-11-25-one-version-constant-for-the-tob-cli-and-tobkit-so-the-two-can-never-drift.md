# Changelog — one version constant for the tob CLI and TobKit

- **Fixed**: the `tob` version literal lived in two places — the CLI's
  `CommandConfiguration` and the `TobKit` instance property — and drifted
  before (the 0.3.0 finding). The version is now one shared constant,
  `TobKit.version` (public static in the TobKit target): the CLI's
  `CommandConfiguration` version and the `TobKit` instance `version`
  property both read it, and no second literal version string lives in the
  CLI target (quest q-6-3, REQ-core-1).
- `tob --version` still prints `0.3.1`; `tob env` still prints
  `🍎 TobKit v0.3.1`. Drift is now structurally impossible; pinned by
  `testCLIVersionLiteralAndTobKitVersionAreBothThreePointOneAndMatch`
  (CLI == instance == static constant, all pinned to `0.3.1`).
