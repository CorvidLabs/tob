---
spec: package.spec.md
---

# Package — testing

## Automated tests

There is no dedicated test file for the package manifest itself; its contract is protected by the build, the lock file, and CI:

- `fledge run build` → task `build` in `fledge.toml`, command `swift build` — the automated check that the manifest parses and both products compile under Swift 6 / StrictConcurrency (REQ-pkg-1, REQ-package-2, REQ-package-3).
- `swift package resolve` on a clean checkout — every dependency lands at the exact revision in `Package.resolved` (REQ-pkg-4).
- CI (`.github/workflows/ci.yml`) — "Build" (`swift build`), "Test" (`swift test`), "Run `tob env`" smoke (REQ-package-5).
- The fledge task surface for this module is `fledge run build` (task `build`) plus the lanes `fledge run lanes verify` / `fledge run lanes check` (`[lanes.verify] steps = ["build", "doctor"]`, `[lanes.check] steps = ["build-release", "doctor"]`) defined in `fledge.toml`.

Automated coverage of the module's REQ ids (`REQ-pkg-1`, `REQ-package-2`, `REQ-package-3`, `REQ-pkg-4`, `REQ-package-5`):

- REQ-pkg-1 — covered by the `swift build` task (Swift 6 / StrictConcurrency / macOS 15).
- REQ-package-2 — the build proves the graph resolves; the dependency-list criterion (Scribe, Plugin, Logging, ArgumentParser, Crypto, plus the in-repo RuneCore path package) is evidenced by manifest review of `Package.swift`.
- REQ-package-3 — covered by the `swift build` task plus the CI HTTPS checkout/build steps (REQ-package-3).
- REQ-pkg-4 — covered by `swift package resolve` and the CI build.
- REQ-package-5 — covered by the CI "Run `tob env`" smoke.

## Manual QA

Short concrete flows, tied to the REQ ids:

- [ ] `rg -n '\.package\(' Package.swift` → only the five external `https://github.com/…` URLs, each with an `exact:` tag, plus the one in-repo `.package(path: "Packages/RuneCore")`, nothing else (REQ-package-3).
- [ ] `rg -n 'from:|\.\.\.|path:' Package.swift` → no version-range dependency survives; the only path entry is the in-repo RuneCore package (REQ-package-3).
- [ ] Diff the five external pins in `Package.swift` against `Package.resolved` (REQ-pkg-4).
- [ ] `rm -rf .build && swift build` → resolution reproducible over HTTPS for external deps, no GitHub SSH key needed (REQ-package-3).
- [ ] `swift build -c release && .build/release/tob --version` → `0.6.0` (REQ-package-5).

## Gaps

Explicit list of REQ ids with no automated or manual QA coverage yet:

- REQ-package-2's dependency-list criterion is evidenced by manifest review (no automated test pins the exact list yet); every other id is evidenced by an automated check (`swift build` via the `fledge run build` task, `swift package resolve`, CI) and by the manual flows in `## Manual QA` above.

Honest residual gap (not an uncovered REQ, an uncovered layer): there is no dedicated automated test file for the package manifest itself, so the package REQ pins are only enforced indirectly through build/resolve/CI runs rather than through a unit test.
