# Lesson bundle: readme-accuracy

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Readme accuracy
- **Kind**: Feature
- **Paths**: README.md
- **Acceptance**: README.md has no struck-through text; every command, flag, default and version it names works as written (FLOW-18): list-models matches the closed #22 behavior, tob quest is documented like the other subcommands, and the project layout names the TobKit files that exist.

## Evidence

- Verification commit: `75d5fdcda10e641847666a73c4b6521bd61a4100`
- Base commit: `8cbf0443badffa3356fd850e45c6da4fd8c5d30a`
- Verified by: `specsync check (no spec in scope)`

## From the change's context.md

# Context

Leif asked for a README accuracy pass after spotting struck-through
sections. Found: one strikethrough (the not-forwarded note under
`tob hc`); a stale claim that `image list-models` "still says otherwise;
that's being fixed in #22" (issue #22 is closed — `list-models` prints
`installed: yes/no` per model today); `tob quest` absent from the
subcommand list although it shipped in 0.3.1 (docs/QUEST.md exists,
Sources/TobKit/Quest.swift exists); and a stale "after today's tests
(#23)" in the model-orchestra section. The layout list also misses
Quest.swift, ComfyUI.swift and Dashboard.swift under Sources/TobKit.

## From the change's testing.md

# Testing

Prose only: the repo's docs checks (fledge run lint; any docs test that
gates README claims) plus a manual pass that every command the README
names appears in `tob --help` and that no `~~` remains. The change's
own check lane runs at the end.

## Where these lessons go

This change declared no affected specs, so there is no module context to fold into.
