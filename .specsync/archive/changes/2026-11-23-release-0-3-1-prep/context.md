---
change: release-0-3-1-prep
artifact: context
---

# Context

Three decisions Leif approved at once ("yes all yes", 2026-11-23, in the q-1 orchestrator
chat), immediately after quest q-1 was finalized and archived:

1. **q-5 — dedupe spec ownership.** Since commit 84f76d4 (pre-0.3.0), both
   `specs/core/core.spec.md` and `specs/image/image.spec.md` claimed
   `Sources/TobKit/TobKit.swift` and `Sources/tob/Tob.swift`, so every unscoped
   `specsync check` failed with duplicate-ownership errors. This blocked q-1's
   verification recording (recorded verbatim there). Fix: image gives up those two
   files; core keeps them.
2. **Drop the `tob image` default subcommand.** The 0.3.0 agent-safety review (vault:
   `2026-11-22-agent-safety-tob-commands-that-start-work-you-cannot-stop`) showed
   `tob image statsu` starts a real generation with the prompt "statsu" because
   `defaultSubcommand: GenerateImage.self` turns unknown words into prompts. Pi always
   passes `generate` explicitly, so Pi is unaffected; the change protects humans and
   scripts.
3. **Version bump to 0.3.1.** The 0.3.0 review also flagged that `tob --version` said
   0.3.0 while `tob env` reported `TobKit v0.2.0` (two literals drifting). Both move to
   0.3.1 together.

Constraints: quest q-1's dispatch forbade starting side quests, but Leif has now decided
these specific items; the rest of q-2…q-6 (quest write races, SIGTERM forwarding, vault
read escapes, `image 3d` path arg, doctor exit codes) remains untouched. The retired
`~/.local/bin/vault` script was moved to `vault.retired` by the orchestrator at Leif's
instruction (outside this repo). Unscoped `specsync check` must pass after the dedupe —
that is the acceptance gate q-1 could not clear.