# Lesson bundle: fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Fix the remaining v0.4.0 review findings F4, F11, F12, F14 (reproduce, fix or write needs-decision options, one finding per commit, full swift test green)
- **Kind**: Feature
- **Specs**: package, pi, dashboard, core
- **Paths**: CHANGELOG.md, README.md, Sources/TobKit/Council.swift, Sources/TobKit/EvidenceLedger.swift, Sources/TobKit/HerdrHarness.swift, Sources/TobKit/Party.swift, Sources/TobKit/ProviderRegistry.swift, Sources/TobKit/TobKit.swift, Sources/tob/Providers.swift, Sources/tob/Tob.swift, Tests/TobKitTests/HarnessTurnHandleTests.swift, Tests/TobKitTests/PartyCastTests.swift, Tests/TobKitTests/ProviderKeysTests.swift, Tests/TobKitTests/WordingDriftTests.swift, docs/
- **Acceptance**: Each of F4, F11, F12, F14 is reproduced on macOS with the real build, then fixed or written up as needs-decision with options; one commit per finding carrying its finding number; full swift test green with the real count; CHANGELOG [Unreleased] and README match the shipped behaviour

## Evidence

- Verification commit: `1d9be2911536ccb25f14b835bc7ae5f448c16786`
- Base commit: `53f6a6a868d76cde4ef42d465d259f57503b1d73`
- Verified by: `specsync check --spec core --spec dashboard --spec package --spec pi`

## From the change's context.md

# Context

## What led here

Fable's external review of tob v0.4.0 (main @ f06f282) returned verdict BLOCK with 14
findings. Ten are already fixed on this branch, one finding per commit with the finding
number in the message: F1 (8b3df76), F2 (b5e2c9d), F3 (6a8bac9), F5 (3be242f), F6
(ba8f29b), F7 (7d94443), F8 (33ba856), F9 (9189a65), F10 (e16c3cb), F13 (d128b0d), plus
the docs batch (2065ee2) and the live-suite doc restore (daadd5f).

## What a session picking this up mid-flight needs to know

- Remaining: **F4, F11, F12, F14**. F4's design semantics are written in
  docs/DESIGN-harness-layer.md (send/wait turn handles, `.unobserved` outcomes); F11 in
  docs/DESIGN-party-layer.md (solo-machine independence); F12 in
  docs/DESIGN-provider-layer.md (off-argv keys, masked-key 401 caution).
- Constraint from the session objective: one finding per commit, finding number in the
  message, full `swift test` green with the real count (386 at base 53f6a6a), CHANGELOG
  [Unreleased] + README updated to match behaviour, and **no human gate or approval
  recorded by an agent** — scope approval belongs to Leif.
- The branch is `v040-findings` in ~/Development/CorvidLabs/work/v040-findings; base for
  the diff is 53f6a6a.
- Chough session: 2026-11-29-v040-f1-f14 (stage plan).

## From the change's testing.md

# Testing

- Each fix lands with a test that fails without the change and passes with it
  (real-argv for command surfaces, per TOB-9).
- Full `swift test` (386 tests as of base 53f6a6a) green after every commit; the real
  count is restated in each commit message.
- `fledge run fmt` and `fledge run lint` exit 0.

## Where these lessons go

- `specs/package/context.md`
- `specs/pi/context.md`
- `specs/dashboard/context.md`
- `specs/core/context.md`
