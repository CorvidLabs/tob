## Modified

### REQUIREMENT REQ-package-2

The package SHALL define exactly these products and targets:

- product `TobKit` (library) ← target `TobKit`;
- product `tob` (executable) ← target `tob`, which depends on `TobKit` only;
- test target `TobKitTests`, depending on `TobKit` and `tob`.

TobKit's declared dependencies SHALL be exactly: `AppState`, `Scribe`, `Plugin`
(Leif's packages), `Logging` (from `swift-log`), and `ArgumentParser` (from
`swift-argument-parser`) — plus the in-repo `RuneCore` path package
(`Packages/RuneCore`, part of tob's own source; Leif's 2026-12-06 ruling A).

Acceptance Criteria:
- `swift build` produces both the `tob` executable and the `TobKit` library.
- No target depends on a product not listed above; the executable never links the
  external packages directly (everything goes through `TobKit`). Satisfies TOB-7
  (Swift package is the build unit for the whole CLI).
- TobKit's dependency list is exactly the five external products (`AppState`, `Scribe`, `Plugin`, `Logging`, `ArgumentParser`) plus `RuneCore`; `TobKitTests` depends on `TobKit` and `tob`; `tob` depends on `TobKit` only (pinned by a manifest-read test or by review of `Package.swift`).

### REQUIREMENT REQ-package-3

**All external package dependencies SHALL be `https://github.com/…` URLs pinned to
exact tags, never local paths and never version ranges.** (Leif, 2026-11-21: "never
local path deps" and "tagged versions only"; Leif, 2026-11-27: HTTPS for tob's deps,
so a stranger without a GitHub SSH key can build; Leif, 2026-12-06, ruling A on the
stranger-accuracy stop: the in-repo path package `Packages/RuneCore` is part of tob's
own source, not an external dependency, so the SHALL covers external dependencies
only.) Concretely, every external entry in `Package.swift`'s `dependencies` array
SHALL use `.package(url: "https://github.com/…", exact: "<tag>")`, the in-repo
package is declared as `.package(path: "Packages/RuneCore")`, and the current pins
are:

| Dependency | URL | Pin |
|------------|-----|-----|
| AppState | `https://github.com/0xLeif/AppState.git` | `exact: "3.1.0"` |
| Scribe | `https://github.com/0xLeif/Scribe.git` | `exact: "3.1.0"` |
| Plugin | `https://github.com/0xLeif/Plugin.git` | `exact: "3.0.0"` |
| swift-log | `https://github.com/apple/swift-log.git` | `exact: "1.17.2"` |
| Cache | `https://github.com/0xLeif/Cache.git` | `exact: "2.1.3"` |
| swift-argument-parser | `https://github.com/apple/swift-argument-parser.git` | `exact: "1.8.2"` |

Transitive dependencies (`swift-log` via Scribe, `Cache` via AppState) SHALL also be
declared explicitly at the same exact tags so SwiftPM fetches them over HTTPS at the
pinned versions; CI (`.github/workflows/ci.yml`) does no URL rewriting — there is no
`git config url.insteadOf` rule.

Acceptance Criteria:
- `rg '\.package\(' Package.swift` shows only HTTPS-URL + `exact:` entries plus the
  one in-repo `.package(path: "Packages/RuneCore")` — no other `.package(path:)`, no
  `from:`, no `…` range, no bare version.
- Bumping an external dependency means changing one `exact:` tag (and
  `Package.resolved`), never introducing a path or range.
- CI builds cleanly on a fresh hosted-runner checkout over HTTPS
  (`.github/workflows/ci.yml`, "Checkout tob" + "Build"); no SSH key and no
  `insteadOf` rewriting is involved.


## Removed

### REQUIREMENT REQ-pkg-3

Superseded by `REQ-package-3` (renamed to the module-prefixed ID) in this change,
amended per Leif's 2026-12-06 ruling A: the SHALL covers external dependencies;
the in-repo path package `Packages/RuneCore` is part of tob's own source.

## Removed

### REQUIREMENT REQ-pkg-2

Superseded by `REQ-package-2` (renamed to the module-prefixed ID) in this change,
amended per Leif's 2026-12-06 ruling A: TobKit's dependency list includes the
in-repo `RuneCore` path package; `TobKitTests` depends on `TobKit` and `tob`.
