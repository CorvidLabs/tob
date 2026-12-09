# Developing tob

Everything a contributor needs to build, test and ship `tob`.

## Build and test

```sh
swift build            # debug build
swift test             # XCTest suite (TobKitTests)
swift build -c release # release build (what fledge run install ships)
```

`fledge` tasks (see `fledge.toml`):

```sh
fledge run build           # swift build
fledge run build-release   # swift build -c release
fledge run install         # release build + install -m 755 to ~/.local/bin
fledge run test-pi         # node --test pi-extensions/tob.test.ts
fledge run doctor          # workspace checks
fledge run bench           # model benchmarks (tools/bench_*.py)
```

`install` uses `install -m 755` on purpose: overwriting a binary in place on
macOS makes the kernel kill it on launch (exit 137).

## Size and complexity limits

Two hard ceilings, enforced by `fledge run lint` (CI runs it with test). The
file-split batch (2026-12-04) emptied the breach allowlist: Tob.swift went to
`Sources/tob/Commands/`, ComfyUI.swift to its `ComfyUI*` files, Character.swift
to `CharacterScorecard.swift` + `CharacterProfile.swift`, and RuneParsers.swift
/ RuneSession.swift to their focused files. `KNOWN_BREACHES` in
`tools/lint_limits.py` is empty — every file is under the ceilings, and any
file that crosses one fails CI:

- **File ceiling: 800 lines.** A file past that carries more than one
  responsibility. Split by responsibility, not by size: `Sources/tob/Commands/`
  holds one file per verb family (the ArgumentParser structs are
  self-contained; the root command and shared helpers stay in `Tob.swift`).
  **Embedded-data exemption:** a file that is one embedded data blob (today
  `ComfyUIWorkflowTemplate.swift`, which carries the 818-line ComfyUI workflow
  JSON) is single-responsibility even past the ceiling; the exemption is the
  `EMBEDDED_DATA_EXEMPT` list in `tools/lint_limits.py`. Never put a code file
  there.
  holds one file per verb family (the ArgumentParser structs are
  self-contained; the root command and shared helpers stay in `Tob.swift`).
- **Function ceiling: cyclomatic complexity 15** (branch points + 1 per
  function: `if`, `guard`, `switch` case, `for`, `while`, `catch`, `&&`,
  `||`, `?:`). Guard-early style stays under it naturally; a function over
  the ceiling gets extracted, not commented.

A breach is a review-blocking finding. The lint task counts both and names
file, lines, and the worst function. Generated or fixture files are exempt
only by an explicit line in the lint script, never by habit.

## Generated surface

Help text, usage strings and error hints are generated from the registered
ArgumentParser command definitions (`Sources/tob/Surface.swift`) — the parser
tree is the single source and the rendered strings are never hand-written. The
rendered help tree is asserted equal to the registered surface, and every hint
that suggests a command names a registered command.
Hand-editing rendered help text is a review-blocking finding.

## Dependencies

Every Swift dependency is fetched by HTTPS URL at an **exact
tag**, never by a local path or a version range:

| Tool | Source | How it's used |
|---|---|---|
| **AppState** | `https://github.com/0xLeif/AppState.git` (exact 3.1.0) | Linked into `TobKit` (state/property-wrapper library) |
| **Scribe** | `https://github.com/0xLeif/Scribe.git` (exact 3.1.0) | Leveled logging via `TobLogger` |
| **Plugin** | `https://github.com/0xLeif/Plugin.git` (exact 3.0.0) | Linked into `TobKit` |
| **swift-argument-parser** | 1.8.2 | The CLI |
| **swift-log**, **Cache** | via Scribe and AppState | Transitive |

Non-Swift pieces `tob` shells out to: `chough` and `specsync` binaries (for
`status`/`doctor`), `hc` (forwarded unchanged), `tools/image-gen.py`
(Python/diffusers), `tools/voice-kokoro.py` (Kokoro-82M), and the `gh`/`git`
CLIs (dashboard).

## Project layout

```
Package.swift
README.md, CHANGELOG.md
fledge.toml                    (build, install, doctor, bench tasks)
.github/workflows/ci.yml       (Archive gate + build, both on ephemeral hosted runners)
Sources/
  TobKit/
    TobKit.swift        (machine info, paths, binary locations)
    Shell.swift         (process runner)
    Chough.swift        (chough binary client, for status/doctor)
    SpecSync.swift      (specsync binary client, for status/doctor)
    RuneParsersText.swift / RuneScreen.swift /
    RuneParsersDetect.swift / RuneTables.swift
                        (the rune terminal parsers, split by responsibility)
    RuneSession.swift   (the rune PTY session)
    RuneSessionPending.swift (send outcome, pending send, prompt scanner)
    Quest.swift         (tob quests: goals, side quests, subquests, handoff notes)
    Character*.swift    (characters: types, scorecard math/compute, profile
                         front matter + panel rendering)
    ComfyUI*.swift      (ComfyUI workflow client: template, builders, image,
                         history, status, client)
    Dashboard.swift     (the live HTML status page)
    HumanIntent.swift   (HI criterion file read/write)
    Vault.swift         (agent vault: init/add/new/find/ls/index/sync/push/path)
    Logging.swift       (Scribe-backed TobLogger)
    Hc.swift            (Herdr Core forwarding)
    Omlx.swift          (oMLX status client: server, memory, models, usage, SSD cache)
    DaemonRune.swift    (daemon-rune socket transport: request/response wire types)
    DaemonRuneClient.swift (client ops over the socket: spawn/read/kill/status)
    DaemonHandle.swift  (idempotent daemon auto-start: probe, start, converge)
    TemplateBodyLoader.swift (seat template body: installed home first, repo mirror fallback)
  tob/
    Tob.swift           (argument-parser CLI: the command tree and handlers)
    Daemon.swift        (tob daemon run/rune ops: owns persistent rune sessions)
Packages/
  RuneCore/             (local SwiftPM package: the rune session engine — PTY, sessions, parsers, screen, tables)
Tests/
  TobKitTests/          (XCTest: command handlers, oMLX parsing, vault/quest/HC — 586 tests)
tools/
  image-gen.py          (Python/diffusers image generation backend)
  voice-kokoro.py       (Kokoro-82M speech)
  bench_*.py            (model benchmarks; still Ollama-only, #18)
pi-extensions/          (Pi extensions installed by fledge run install)
herdr-templates/        (copies of the Herdr Core agent templates)
agents/                 (each local model's profile, blog and knowledge; see agents/INDEX.md)
docs/                   (these docs, images/, research notes)
```

## CI

`.github/workflows/ci.yml` has two jobs:

1. **Archive** — the Chough session gate (`.chough/sessions/*/session.md`
   must not exist) and the SpecSync archive gate (nothing open under
   `.specsync/changes/`). An unarchived change or an open session does not
   build.
2. **build** — `swift build` + `swift test`.

While the repository is private, the CI and chough-labels jobs run on the
CorvidLabs CI Mac (`[self-hosted, macOS, ARM64]`) — no stranger-authored code
ever executes on a self-hosted machine (REQ-ci-1's two-phase policy: fork PRs
additionally require maintainer approval before any workflow runs). The
release workflow always stays on a hosted `macos-15` runner. At the
visibility flip, every workflow returns to hosted-only runners in the same
change. `.github/workflows/release.yml` runs on `v*` tags: release build, packaged as
`tob-<arch>-apple-darwin.tar.gz`, and attached to the GitHub release for
`scripts/install.sh`.

## House rules

- **Chough first:** this repo adopts Chough + SpecSync. Every edit of code,
  tests or docs goes through a change: `chough change new …`, verify, then
  human gates. Never edit requirement text by hand.
- **No secrets in code or logs.** `tob omlx status` and the dashboard read the
  oMLX sub key from the Keychain and never print it.
- **English only** in docs, commits and records.
