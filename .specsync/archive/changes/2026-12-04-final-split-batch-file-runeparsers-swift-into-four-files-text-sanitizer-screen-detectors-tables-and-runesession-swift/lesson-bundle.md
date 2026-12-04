# Lesson bundle: final-split-batch-file-runeparsers-swift-into-four-files-text-sanitizer-screen-detectors-tables-and-runesession-swift

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Final split-batch file: RuneParsers.swift into four files (text sanitizer, screen, detectors, tables) and RuneSession.swift into session + pending-send; every file under 800; the last two allowlist entries die and the allowlist becomes empty
- **Kind**: Refactor
- **Specs**: core
- **Paths**: Sources/TobKit/RuneParsers.swift, Sources/TobKit/RuneParsersText.swift, Sources/TobKit/RuneScreen.swift, Sources/TobKit/RuneParsersDetect.swift, Sources/TobKit/RuneTables.swift, Sources/TobKit/RuneSession.swift, Sources/TobKit/RuneSessionPending.swift, tools/lint_limits.py, docs/DEVELOPERS.md
- **Acceptance**: lint exit 0 with an EMPTY KNOWN_BREACHES (no breach lines, no removable warnings); five new files all under 800; swift test 484/0 or better twice; rune and herdr live legs green; no behavior change.

## Evidence

- Verification commit: `4189b3d9cef1905df1283a664a288a82d5bce390`
- Base commit: `52e0bbd8f1b3e15edd2f645868bc3d467c3671b1`
- Verified by: `specsync check --spec core`

## From the change's context.md

# Context

Last two breaches of the batch (REQ-core-46 Tob, 47 ComfyUI, 48 Character done).
After this, tools/lint_limits.py's KNOWN_BREACHES is empty and the 800-line
ceiling holds for the whole repo.

## From the change's design.md

# Design

RuneParsers.swift (1,178) by MARK boundaries:

| New file | Content | ~Lines |
|----------|---------|--------|
| RuneParsersText.swift | L1-133: RuneTextSanitizer + ANSI scanning | ~133 |
| RuneScreen.swift | L134-819: RuneScreenCell + ScreenRenderer | ~686 |
| RuneParsersDetect.swift | L820-927: RuneCharacterWidth + RunePromptDetector | ~108 |
| RuneTables.swift | L928-end: RuneTableParser + RuneKeyValueParser | ~251 |

RuneSession.swift (868):

| New file | Content | ~Lines |
|----------|---------|--------|
| RuneSessionPending.swift | L1-412: RuneSendOutcome, PendingSend (+echo), PromptScanner | ~412 |
| RuneSession.swift (stays) | L413-end: the RuneSession class | ~456 |

Pure code motion, same module.

## From the change's testing.md

# Testing

- swift build 0; swift test twice, 0 failures; lint exit 0, allowlist empty.
- Rune live leg green post-split (rune backend exercised the parsers).

## Requirement evidence

| Requirement | Evidence |
|-------------|----------|
| REQ-core-49 | RuneParsers.swift (1,178) -> RuneParsersText 134, RuneScreen 687, RuneParsersDetect 101, RuneTables 261; RuneSession.swift (868) -> RuneSession 458 + RuneSessionPending 413; both allowlist entries deleted, KNOWN_BREACHES empty, lint exit 0; swift test 484/0 twice; rune + herdr live legs green. |

## Where these lessons go

- `specs/core/context.md`
