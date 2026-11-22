---
spec: package.spec.md
---

# Package — testing

## Automated Testing

There is no dedicated test file for the package manifest itself. Its contract is
protected by the build, the lock file, and CI:

| Test / Check | Type | What It Covers |
|--------------|------|----------------|
| `swift build` (`fledge run build`) | Build | The manifest parses, all six dependencies resolve from their SSH URLs at their pinned tags, both products compile under Swift 6 / StrictConcurrency (REQ-pkg-1, REQ-pkg-2, REQ-pkg-3). |
| `swift package resolve` on a clean checkout (after `rm -rf .build`) | Resolve | Every dependency lands at the exact revision in `Package.resolved` — no drift (REQ-pkg-4). |
| `.github/workflows/ci.yml` → "Configure git to fetch GitHub over SSH" + "Build" + "Test" | CI | A fresh checkout builds and tests using only SSH to github.com, with the HTTPS→SSH `insteadOf` mapping (REQ-pkg-3, REQ-pkg-4). |
| `.github/workflows/ci.yml` → "Run `tob env`" | CI smoke | The built executable reports the environment (version cross-check with REQ-pkg-5). |
| `rg '\.package\(' Package.swift` (manual, below) | Lint | Only SSH-URL + `exact:` entries; no path deps, no ranges (REQ-pkg-3). |

## Manual Testing

- [ ] `rg -n '\.package\(' Package.swift`: output shows exactly the six
  `git@github.com:…` URLs, each with an `exact:` tag, and nothing else (REQ-pkg-3).
- [ ] `rg -n 'from:|\.\.\.|path:' Package.swift`: no version-range or local-path
  dependency survives (REQ-pkg-3).
- [ ] Diff the six pins in `Package.swift` against the six pins in `Package.resolved`
  (version + revision table in REQ-pkg-4): they agree (REQ-pkg-4).
- [ ] `rm -rf .build && swift build`: resolution is reproducible and completes without
  hitting any HTTPS endpoint (watch the fetch log; all `git@github.com`) (REQ-pkg-3).
- [ ] `swift build -c release && .build/release/tob --version` → `0.1.0`
  (`fledge run install-release` does this and also installs to `~/.local/bin`)
  (REQ-pkg-5).
- [ ] `swift test`: the full XCTest suite (dashboard, omlx, image-models) passes
  against the pinned dependencies (cross-module; suites are bound in their own
  contracts).
- [ ] Pin a hypothetical bump (dry run, do not commit): change one `exact:` tag, run
  `swift package resolve`, and confirm `Package.resolved` updates in lockstep — then
  revert (REQ-pkg-4).

## Edge Cases & Boundary Conditions

| Scenario | Expected Behavior |
|----------|-------------------|
| Fresh clone with the default (no-mapping) git config | Direct dependencies fetch fine (they are SSH); any transitive HTTPS URL would fail — the manifest declares all known transitives over SSH to avoid this (REQ-pkg-3). CI adds the `insteadOf` safety net. |
| SSH key unavailable (CI runner without agent) | Resolution fails loudly with a git auth error; nothing silently builds stale code. |
| A tag is deleted/moved upstream | `exact:` + lock revision pin the commit; `swift package resolve` fetches the locked revision, not the (moved) tag. |
| `Package.resolved` edited by hand | `swift build` re-resolves against the manifest pins; a mismatched hand-edit is overwritten or fails — the committed file is the source of truth (REQ-pkg-4). |
| Adding a new external dependency | Must enter as `git@github.com:` + `exact:` in the same commit as its `Package.resolved` entry; a path or range dep is a review blocker (REQ-pkg-3). |
| Tools version bump (to 6.1+) | Requires updating `// swift-tools-version:` and re-checking the `swiftLanguageModes`/platform declarations; out of scope today. |
