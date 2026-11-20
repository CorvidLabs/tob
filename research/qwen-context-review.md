# Second-check review: `tob context`

**Reviewer:** qwen3.8 (secondary / fast check — NOT the primary reviewer; primary = nemotron-super)
**Repo:** /Users/tob/Development/_tob (LocalTools, Swift 6, swift-tools 6.0, Swift 6.4.2)
**Scope:** read-only review of the `context` command. No source edited, nothing staged/committed.
**Date:** 2026-11-19

---

## What I looked at

- `Sources/tob/main.swift` — `Context`, `Show`, `Remember`, `Recall` (lines ~439–611), plus the
  surrounding `AsyncParsableCommand` wiring and the `Tob` subcommand list.
- `Sources/TobKit/TobKit.swift` — `TobKit` paths (`tobWorkspace`, `choughProject`, `lifeNotesVault`,
  `homeDirectory`, binary paths).
- `Sources/TobKit/Chough.swift`, `SpecSync.swift`, `Obsidian.swift`, `Shell.swift` — the clients
  that `Show` drives, and `Shell.run` / `Shell.Result` for the concurrency picture.
- `Package.swift` — confirms `StrictConcurrency` experimental feature + `swiftLanguageModes: [.v6]`.
- Ran `swift build` (clean), and the built binary for `context --help`, `context recall`,
  `context remember --help` (read-only subcommands only).

## Verdict: no real bugs found

Correctness of paths, directory creation, date formatting, and read/write/append logic is sound.
Build is clean under Swift 6 + StrictConcurrency. No actor-isolation or Sendable problems.

## Findings (all cosmetic / minor — none blocking)

1. **Leading blank line in a freshly created `context.md`.** `Remember` builds
   `entry = "\n### \(stamp)\n\(text)\n"` and, in the "file doesn't exist" branch, writes `entry`
   verbatim — so a new file starts with a stray `\n`. Confirmed via `od -c` on the live
   `.tob/context.md` (first byte is `\n`). `Show`/`Recall` both `.trimmingCharacters(in:
   .whitespacesAndNewlines)` before printing, so it's invisible in output, but the raw file carries
   a leading blank line. Cosmetic.

2. **`remember` echoes the raw `text`, not the line actually stored** (`print("remembered: \(text)")`).
   The user never sees the timestamp that was written. Minor UX.

3. **`remember` takes a single positional `String`** (`var text: String`) → multi-word input must be
   quoted; unquoted multi-token input would be rejected by ArgumentParser. Help shows `<text>`
   singular, so it's documented, but a variadic `Array<String>` joined by spaces would be friendlier.
   Minor UX.

4. **`Show` chough status prints stdout + an exit-code note but ignores `standardError`.** If `chough
   status` writes to stderr, it's dropped from the briefing. Minor.

5. **Variable misnomer:** in `Show`, `let lines = result.standardOutput.trimmingCharacters(...)`
   holds the *entire* trimmed (possibly multi-line) output, not "lines". Cosmetic.

6. **`Show.run()` is declared `async` but performs no `await`** — the chough/specsync calls are
   synchronous `Process` calls (`waitUntilExit`). Harmless for a CLI, but the `async` is vestigial
   and the blocking I/O runs on the cooperative pool. Not a bug.

## Error handling

- Well-guarded in the common paths: `Show` checks `fileExists` before reading memory; `Recall` guards
  a missing file with a helpful "use `remember`" message; chough/specsync failures are `do/catch`ed
  and printed inline.
- **Edge cases fall through to raw throws (acceptable but not user-friendly):**
  - `Show`/`Recall` use `try String(contentsOf:encoding: .utf8)` unguarded — if the file *exists*
    but is unreadable or not valid UTF-8, the command throws a raw error / non-zero exit instead of a
    friendly message. Edge case only.
  - `Remember`'s `createDirectory(withIntermediateDirectories:true)` failure propagates as a raw
    error (no "could not create context dir" message). Acceptable.
- No concurrency-related error paths.

## Swift 6 strict concurrency

- **No findings.** `TobKit`, `Shell.Result`, `ChoughClient`, `SpecSyncClient`, `ObsidianClient` are
  structs whose stored properties are all Sendable (`String`, `URL`, `Int32`) → implicitly Sendable.
  `DateFormatter` is a local var confined to the *synchronous* `Remember.run()`, so it never crosses
  an isolation boundary. `FileManager.default` is thread-safe. Nothing is passed across a suspension
  boundary, and no `@Sendable` closures / actor hops are involved.
- `swift build` (StrictConcurrency on) completes with **zero warnings or diagnostics**.

## Correctness spot-checks (all passed)

- `contextFile` resolves to `~/Development/_tob/.tob/context.md` — matches the file that actually
  exists on disk. ✓
- `Remember` creates `.../.tob` via `createDirectory(withIntermediateDirectories: true)` using
  `ctxFile.deletingLastPathComponent()`. ✓
- Date format `yyyy-MM-dd HH:mm:ss` is locale-independent (numeric-only, no AM/PM); observed output
  `### 2026-11-19 21:16:07`. ✓
- Append path adds a `\n` when existing content lacks a trailing newline, then atomic write
  (`write(to:atomically:true)`). ✓
- `Context` default subcommand is `Show`; `tob context` with no subcommand runs the briefing. ✓

## Not exercised (to stay read-only)

- `remember`'s actual write path (would append to `.tob/context.md`, which is gitignored but still a
  mutation).
- The live `chough status` / `specsync check` branches in `Show` (would shell out to real projects).
  Their code is simple and guarded, but I did not run them.

## Confidence: 4 / 5

Thorough read + clean build + read-only runtime smoke of `recall`/`--help`. Docked one point only
because I intentionally did not exercise the `remember` write path or the live chough/specsync
branches (deliberate, to keep the review non-mutating). No correctness or concurrency issues seen;
findings are all cosmetic/UX polish.

## Recommendation

No fix required for correctness or safety. If polish is wanted: drop the leading `\n` from `entry`
(findings #1), echo the stored timestamp in `remember` (#2), and consider a variadic text arg (#3).
These are optional and non-blocking.
