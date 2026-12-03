# Plan

## Approach
Port in the design's module order, each piece against the Ruby source in
`~/Development/CorvidLabs/work/rune-swift-design` (`lib/rune/`, `docs/HLD.md`):
(1) `pty_runner` (PTYRunner, RunCommand, Script, UTF8StreamDecoder,
OutputLimiter, ExecArgv); (2) `result` envelope; (3) `parsers`
(TextSanitizer, ScreenRenderer, PromptDetector, TableParser, KeyValueParser,
CharacterWidth); (4) `session` (Store, Supervisor, PendingSend, Client,
Attachment, Transcript, PromptScanner); (5) `RuneHarness` adapting the port
to the `Harness` trait; (6) backend selection (rune default when Herdr
absent) + live-suite support.

## Out of scope
- `cli` and `watch` modules (Fable delta round 2: Ruby-only).
- Provider layer and model runtimes (separate plan items).

## Steps
1. PTY runner + result envelope, unit-tested against real PTYs.
2. Parsers (sanitizer, screen renderer, prompt detector), each against Ruby
   fixture transcripts.
3. Session core (store, supervisor, client), parity-tested.
4. RuneHarness trait adapter + tob wiring + backend selection.
5. Live-suite proof + full suite green; review; finalize.

## Risks
- PTY behaviour differences Swift vs Ruby (signal handling, UTF-8 chunking) —
  mitigated by porting the decoder/limiter behaviour-for-behaviour with the
  parity table as the checklist.
- Prompt detection false positives — carry Ruby's PromptScanner logic
  unchanged.

## Constraints consulted
- `docs/DESIGN-rune-swift-port.md` (council-approved, Leif-approved 2026-11-24).
- `docs/DESIGN-harness-layer.md` — the trait.
- Ruby source at `~/Development/CorvidLabs/work/rune-swift-design` (lib/rune,
  docs/HLD.md).
