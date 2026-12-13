---
id: tob-agent-status-and-tob-agents-render-through-the-shared-board-renderer-s-vocabulary-state-glyphs-with-text-labels
state: verifying
type: feature
base_commit: b855d6f3e844b01046bf28236c69ce4548385211
---

# Tob agent status and tob agents render through the shared board renderer's vocabulary: state glyphs with text labels, tree/tabular alignment from BoardRenderer, never color-only, byte-stable plain output

## Intent

tob agent status and tob agents render through the shared board renderer's vocabulary: state glyphs with text labels, tree/tabular alignment from BoardRenderer, never color-only, byte-stable plain output

## Affected Canonical Specs

- `core`

## Acceptance Criteria

- AC1: the party table in tob agent status renders each seat's state with the shared BoardStatus glyph AND its text label (glyph never alone); done/active/waiting/blocked map to the shared vocabulary and unknown state words render the neutral glyph with the raw word as label. AC2: tob agents renders each agent line with the same status vocabulary and glyph+label pairs. AC3: with color disabled (no terminal or NO_COLOR) the output contains no ANSI escape bytes, including the --ascii / C-locale path, which never carries ANSI; with color enabled the same render plus color codes — glyphs, labels and alignment identical. AC4: rendering the same input twice yields byte-identical output; the renderer stays pure (no file/env/terminal I/O); party-table alignment is pinned by golden full-line rows. AC5: behavior beyond the status vocabulary is unchanged: same JSON keys and fields, same exit codes, same error messages; the full test suite passes.

## No-spec Rationale

Not applicable
