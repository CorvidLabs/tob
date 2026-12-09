---
spec: package.spec.md
---

# Package — requirements

`Package.swift` and `Package.resolved` — the SwiftPM definition of the `tob` package:
what it builds, and exactly which dependencies it fetches.

## Requirements

### REQ-pkg-1 — Package identity and language settings

The package SHALL be named `Tob`, use `swift-tools-version: 6.0`, target
`macOS(.v15)` as its only platform, compile in Swift language mode `.v6`, and enable the
`StrictConcurrency` experimental feature on **every** target (`TobKit`, `tob`,
`TobKitTests`).

Acceptance criteria:
- `swift build` succeeds on this Mac (Swift 6.4.2, Xcode 27.2) with strict concurrency
  checking active — data-race-unsafe code is a build error, not a warning.
- The tools-version comment and the header comment state the package's purpose and that
  dependencies come over HTTPS (`https://github.com/…`).

### REQ-package-2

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

### REQ-package-3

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

### REQ-pkg-4 — Locked resolutions

`Package.resolved` SHALL pin each dependency to an exact commit `revision` **and** the
tag `version` that the `exact:` pins demand, so every build on every machine resolves
identical code. The current lock (version-3 format, with `originHash`) is:

| Identity | Version | Revision |
|----------|---------|----------|
| `appstate` | 3.1.0 | `69d692c665ddf38fcd8963a716376ceccc034476` |
| `cache` | 2.1.3 | `a959a473d81da9aeb17dac7c050f0a07775f2c18` |
| `plugin` | 3.0.0 | `bd66202a737bc1557ba55bb757837db83e240909` |
| `scribe` | 3.1.0 | `97ae851b9f082107f6357b780a518b34c8bbb8f0` |
| `swift-argument-parser` | 1.8.2 | `6a52f3251125d74daf04fcbd5e6f08a75d074382` |
| `swift-log` | 1.17.2 | `c7413d967b97aae67c46452bf7645bdb7b200e8e` |

Acceptance criteria:
- `swift package resolve` on a clean checkout reports every dependency at the revision
  above (no re-resolution drift).
- A change to a dependency tag that doesn't update `Package.resolved` in the same commit
  is a review finding: the lock and the manifest must move together.

### REQ-package-5 — Version

The `tob` executable SHALL report version `0.6.0` (set in the command configuration,
`Sources/tob/Tob.swift`), and the TobKit library's internal version SHALL be `0.6.0`.
The package manifest is version-agnostic: it carries no version field of its own, and
release versioning follows the CLI version.

Acceptance Criteria:
- `tob --version` prints `0.6.0`.
- `tob env` prints `TobKit v0.6.0`.

## Constraints

- **HTTPS for external GitHub dependencies.** Every external dependency repo is
  public, so all external dependency URLs are `https://github.com/…`
  (REQ-package-3, Leif 2026-11-27) and a build needs no GitHub SSH key; CI
  carries no `insteadOf` mapping.
- **Reproducible builds.** Exact tags + committed lock file mean the same source
  resolves the same dependency bits everywhere (REQ-package-3, REQ-pkg-4).
- **No local-path external dependencies.** Even for a temporary local experiment,
  the committed manifest must not gain a `.package(path:)` entry for an external
  dependency; the in-repo path package `Packages/RuneCore` is tob's own source
  (REQ-package-3, Leif's 2026-12-06 ruling A).
- **macOS 15+ floor.** The package may use any API available on macOS 15; no conditional
  compilation for older OSes is required.

## Out of Scope

- The CI workflow itself (`.github/workflows/ci.yml`) — it consumes the package; only its
  dependency-related behaviour (checkout + resolve, `swift build`/`swift test`, `tob env`,
  `tob doctor || true`) is relevant here.
- What the targets contain — the module contracts (core, omlx, dashboard, image, vault,
  pi) describe the code inside `TobKit`, `tob`, and the tools.
- Publishing: the package is not published; it is built from source on this Mac and in
  its self-hosted CI only.
