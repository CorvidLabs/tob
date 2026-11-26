---
change: tob-doctor-exits-1-when-chough-or-specsync-is-unavailable-or-the-project-root-is-missing
artifact: plan
---

# Plan

## Approach

One file, three small edits in `Doctor.run()` (`Sources/tob/Tob.swift`):

1. Before the child section: `FileManager.default.fileExists(atPath:
   rootURL.path)` check; on missing root write a plain line to stderr
   (`tob doctor: no such project root at <path>`) and `throw ExitCode(1)`.
2. Both `catch` blocks: after the existing annotation print, append
   `TobFailure(failed: "chough binary" / "specsync binary", subject:
   <binary path>, nextAction: "install or repair the binary at <path>")`.
   The existing final `if !failures.isEmpty` block then prints the `✗`
   lines and throws `ExitCode(1)` — no new exit path needed.
3. Make the clients injectable for real-path tests: add an internal
   `init(chough: ChoughClient, specsync: SpecSyncClient, root: String?)` and
   have the parser-synthesised path use it (ArgumentParser keeps the no-arg
   `init` as a convenience calling the injected form with the canonical
   TobKit clients). No public API change.

## Out of scope

- `tob status` (separate command, separate exit-code question — untouched).
- The stderr-vs-stdout placement of the `✗` failure lines (quest q-6-5).
- Installing/repairing the binaries themselves.

## Steps

1. Missing-root fail-fast check.
2. Failure recording in both catches.
3. Injectable clients init.
4. Tests in `Tests/TobKitTests/TobCommandTests.swift` (see testing.md).
5. `swift build && swift test`; `fledge run fmt/test/lint`; changelog entry.

## Risks

- Agents script against `doctor` completing with 0: the behaviour change is
  the point (TOB-6); it is announced in the changelog.
- The injectable init must not change the default path: the canonical init
  still builds clients from `TobKit` exactly as today (old input passes).

## Constraints consulted

- TOB-6 (loud failures, plain next action) and TOB-2 (non-zero exit for
  shell agents).
- Core spec "Loud failures" constraint; the stale "exits 0 on child failure"
  sentence in REQ-core-5 is corrected by the delta.
