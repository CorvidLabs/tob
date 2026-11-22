---
spec: core.spec.md
---

# Core — testing

## Automated Testing

There is **no dedicated XCTest suite for the core commands today** — `Tests/TobKitTests/`
contains only `DashboardTests.swift`, `OmlxTests.swift`, and `ImageModelsTests.swift`
(other modules' contracts bind them). Core is covered indirectly by:

| Test File | Type | What It Covers |
|-----------|------|----------------|
| `.github/workflows/ci.yml` (step "Build"/"Test") | CI | `swift build` + `swift test` compile every core file under Swift 6 language mode with StrictConcurrency. |
| `.github/workflows/ci.yml` (step "Run `tob env`") | CI smoke | `swift run tob env` exits 0 — exercises `TobKit` paths, `environmentSummary`, `orchestraSummary` (REQ-core-2, REQ-core-10). |
| `.github/workflows/ci.yml` (step "Run doctor (local project only)") | CI smoke | `swift run tob doctor \|\| true` — exercises the `chough`/`specsync` shell-out clients and the status renderer (REQ-core-5, REQ-core-6, REQ-core-14); the `\|\| true` means the child-failure path is expected and tolerated. |

Gap (honest): the command handlers in `Sources/tob/main.swift` (REQ-core-1…REQ-core-13)
have no unit tests. `Shell.run`'s stream/exit-code separation and `HumanIntentClient`
round-trip (REQ-core-14, REQ-core-15) are untested. TOB-9 (test real paths) is not yet met
for core.

## Manual Testing

- [ ] `tob --help` and `tob <cmd> --help` for each of `env`, `projects`, `status`, `doctor`, `notes`, `state`, `log`, `context`, `guide`, `hc`, `voice`: readable abstract, all options listed (TOB-1).
- [ ] `tob env`: paths match the machine (`~/Development/_tob`, `~/Private/notes`, binary paths), orchestra block shows the three models and the retired list (REQ-core-2, REQ-core-10).
- [ ] `tob projects` on this Mac lists `_tob`, the CorvidLabs projects with chough/specsync tags, and `_notes` as `obsidian-vault` (REQ-core-3).
- [ ] `tob status`: per-project sections appear for projects with `.chough`/`.specsync`; a project with neither prints `(no chough or specsync records)` (REQ-core-4).
- [ ] `tob doctor -r ~/Development/_tob` (a non-chough root): both sections degrade gracefully and the report still ends `═══ doctor complete ═══` (REQ-core-5).
- [ ] `tob doctor` inside a chough project with **no open session**: prints the muted hint `(no open chough session — run `chough session new <key>` to start one)` and no raw stderr dump (REQ-core-6).
- [ ] Memory round-trip: `tob context remember "checklist done" --domain work` → `tob context recall --domain work` shows a dated `###` entry; `tob context list-domains` shows `• work`; the briefing (`tob context`) shows it under `[work]` (REQ-core-7).
- [ ] `tob context search <word-you-know-is-in-a-vault-note>`: returns the note with a snippet; a nonsense query prints the no-match line (REQ-core-7).
- [ ] `tob notes list` → `tob notes read <one-of-them>` → `tob notes append <scratch note> "Title" "Body"`; re-read shows the `### Title` entry with an ISO-8601 timestamp (REQ-core-8).
- [ ] `tob guide` (topic list) and each topic page; `tob guide bogus` prints the unknown-topic line (REQ-core-9).
- [ ] `tob hc ls` and `tob hc read <name>` behave exactly like bare `hc ls` / `hc read <name>`; a failing `hc` call (e.g. `tob hc read stopped-terminal`) exits non-zero (REQ-core-11).
- [ ] `tob voice list-voices` prints the system voice table; `tob voice speak "test" --voice Samantha` speaks; `tob voice generate "test" --out /tmp/tob-voice-test.wav` either synthesizes or prints the venv setup hint (exit 0) (REQ-core-12).
- [ ] `tob log -l warning "x"` prints `[WARNING] x`; `tob log -l bogus "x"` exits non-zero; `tob state` prints the AppState lines (REQ-core-13).

## Edge Cases & Boundary Conditions

| Scenario | Expected Behavior |
|----------|-------------------|
| `chough` binary missing | `status`/`doctor`/`context` print `(chough unavailable: …)` and continue; report still completes. |
| `specsync` binary missing | `(specsync unavailable: …)` / `✗ <project> (unavailable: …)`; command continues. |
| `chough status` exits 1, empty stdout, stderr `Error: no open session` | Muted hint line only — never the raw stderr dump (renderer, REQ-core-6). |
| `tob notes append` to a path in a directory that doesn't exist | Parent directories are created; the note is created with the entry as its whole content. |
| `tob notes` with no subcommand | ArgumentParser error (non-zero) — `command` argument is required. |
| `tob context recall` for an empty domain | Hint line naming `tob context remember … --domain <d>`, exit 0. |
| Legacy flat `<workspace>/.tob/context.md` present | Briefing shows it under `[general — legacy context.md]` in addition to domain files. |
| `hc` binary missing | `tob hc` prints the not-found line + install hint, exits 1. |
| `say` binary exits non-zero (e.g. missing voice) | `tob voice speak` prints `say exited with status N` but exits 0 (current behaviour). |
| Kokoro venv/script/weights missing | `tob voice generate` prints the setup hint, exits 0. |
| Unknown `tob log` level | Non-zero exit with the `unknown level:` message. |

## Open Questions

- `tob status` and `tob doctor` exit 0 even when `specsync check` or `chough status`
  reports a non-zero exit (the report is annotated instead). This conflicts with TOB-6
  ("every failure exits non-zero"). Current behaviour is documented above; whether they
  should propagate the worst child exit code is a decision for Leif.
- `tob projects -r <root>` only changes the printed header — the scanned project list is
  the fixed known-roots list. Whether `-r` should actually scan the given root is undecided.
