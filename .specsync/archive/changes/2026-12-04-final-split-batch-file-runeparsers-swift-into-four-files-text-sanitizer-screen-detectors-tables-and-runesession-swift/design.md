---
change: final-split-batch-file-runeparsers-swift-into-four-files-text-sanitizer-screen-detectors-tables-and-runesession-swift
artifact: design
---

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
