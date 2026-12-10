---
title: "Provider layer design — any OpenAI-compatible AI endpoint as a provider profile"
date: 2026-11-24
author_model: omlx/flint-oQ4e (2026-11-24; the authoring model, retired 2026-12-06 — provenance, not a current seat)
family: Recursive
role: worker / designer
kind: design
tags: [provider-layer, omlx, design, quest-q-11, tob-issue-34]
sources: [quest q-11, subquest q-11-1, tob issue 34, docs/OMLX.md, docs/MODELS.md, docs/ORCHESTRATION.md, docs/COMFYUI.md, docs/evidence/pi-models-redacted.json (redacted extract of ~/.pi/agent/models.json), Sources/TobKit/Omlx.swift, Sources/tob/Tob.swift]
agent_review: pass  # council delta round 9 (Astra + Fable)
human_review: approved  # Leif, pi chat, 2026-11-24: 'I approve'
---

# Design: tob's provider layer — any OpenAI-compatible AI endpoint as a provider profile

- **Quest:** q-11 — tob provider layer: any-AI support — model providers as base-url + key
  profiles (oMLX, Ollama, llama.cpp, cloud), local-rich features feature-detected with graceful
  skips.
- **Subquest:** q-11-1 — design the provider config schema (`~/.config/tob/providers.toml`:
  name, base_url, api_key_ref, model list) plus a `tob providers` subcommand spec with one oMLX
  worked example.
- **Origin:** tob issue 34.
- **Change kind:** **design only**. No product code. `Sources/` and `Package.swift` are not
  touched by this change; implementation is a later slice.

## 1. Purpose and scope

The quest exists because tob's model wiring is currently hard-wired in three places that must
agree about one fact: which endpoint serves which model, with which key, with which context
window.

1. **Pi** holds the provider registry: `~/.pi/agent/models.json` has the `omlx` provider (base
   `http://127.0.0.1:8000/v1`, API `openai-completions`, key ref resolved by Pi through
   `!security find-generic-password -s omlx-agents -w`) plus the context-window variants
   `omlx-128k`, `omlx-256k`, `omlx-512k`, `omlx-1m`, each with its own per-model
   `contextWindow` / `maxTokens`.
2. **tob** holds a local oMLX client: `Sources/TobKit/Omlx.swift` (`OmlxClient`, base
   `http://127.0.0.1:8000`, key via `$OMLX_API_KEY` else Keychain item `omlx`; endpoints
   `/api/status`, `/v1/models/status`, `/admin/api/usage`), surfaced as `tob omlx status`
   (`--url`, `--range`, `--json`).
3. **The Herdr templates** pin seat → model: `glm53-orchestrator` → `omlx/GLM-5.3-Flash-oQ4e-mtp`,
   `qwen4-checker` → `omlx/Qwen4-35B-A3B-oQ6e-mtp`, `bonsai-worker` → `omlx/Ternary-Bonsai-2.5-27B-mlx-2bit`, and so on.

The provider layer therefore answers: *any OpenAI-compatible AI endpoint as a provider
profile* — oMLX, Ollama, llama.cpp, cloud — represented uniformly, bound per seat, and
mapped onto the existing orchestra seats.

This change delivers the design only. It does not add the registry, the CLI, or the tests.

## 2. Baseline

### 2.1 oMLX

- OpenAI-compatible server, localhost only, Homebrew service `sh.brew.omlx`.
- Two keys: main key (Keychain `omlx` / `~/.omlx/settings.json`) and agents' sub key
  (Keychain `omlx-agents`). **Agents use the sub key.**
- Endpoints: `GET /health`, `GET /api/status`, `GET /v1/models/status`,
  `GET /admin/api/usage?range=<r>`. `/admin/api/*` is for the dashboard/main key and must not
  be called by agents.
- Context windows (docs/MODELS.md, measured 2026-11-21): every seated model runs with a
  **256K window (262,144 tokens)** in Pi; GLM's native max is 1,048,576, Qwen's and Flint's are
  262,144. `maxTokens` per model: GLM 65,536, Qwen 32,768, Flint 65,536; compaction reserves
  40,960–49,152 per model.

### 2.2 Pi wiring

`~/.pi/agent/models.json`:

```json
{
  "providers": {
    "omlx": {
      "baseUrl": "http://127.0.0.1:8000/v1",
      "api": "openai-completions",
      "apiKey": "!security find-generic-password -s omlx-agents -w",
      "models": [
        { "id": "Qwen3.8-27B-oQ6e-mtp", "contextWindow": 262144, "maxTokens": 32768, ... },
        { "id": "Qwen4-35B-A3B-oQ6e-mtp", "contextWindow": 262144, "maxTokens": 32768, ... },
        { "id": "GLM-5.3-Flash-oQ4e-mtp", "contextWindow": 262144, "maxTokens": 65536, ... }
      ]
    }
  }
}
```

plus the context-window variants `omlx-128k`, `omlx-256k`, `omlx-512k`, `omlx-1m`.

### 2.3 Local-rich features today

| Feature | Transport | Default | Detection today | Graceful skip today |
|---|---|---|---|---|
| oMLX | OpenAI-compatible (`/v1/*`, `/api/status`) | `http://127.0.0.1:8000/v1` | no dedicated probe today; first call is `GET /api/status` (Omlx.swift `fetchStatus`) | `oMLX is not reachable at <url> (start it with: omlx start)`; exit 1 |
| ComfyUI | custom (`/system_stats`, `/prompt`, `/history/<id>`, `/view`, `/upload/image`) | `http://127.0.0.1:8188` | `GET /system_stats` | `ComfyUI isn't running at <url>; start it in the comfyui terminal`; exit 1 |
| Kokoro | local Python venv + weights | `~/venvs/kokoro`, `tools/voice-kokoro.py`, `models/voice/kokoro-v1_0.pth` + `af_heart.pt` | file-existence checks | `🔊 voice generate — Kokoro venv not found at …`; helper/model missing → same style |

## 3. The `providers.toml` schema

Proposed file: `~/.config/tob/providers.toml` (a human- and agent-editable config file; refs
only, never literals).

```toml
# tob provider profiles — keys hold Keychain refs, never literal secrets.

[providers.omlx]
name = "omlx"
base_url = "http://127.0.0.1:8000/v1"
api_key_ref = "tob.127.0.0.1:8000/omlx"   # Keychain item (origin-namespaced §3.2); created once by copying the legacy omlx-agents secret on first resolution

[providers.omlx.models]
"GLM-5.3-Flash-oQ4e-mtp" = { context_window = 262144, max_tokens = 65536 }
"Qwen3.8-27B-oQ6e-mtp" = { context_window = 262144, max_tokens = 32768 }
"Qwen4-35B-A3B-oQ6e-mtp" = { context_window = 262144, max_tokens = 32768 }
```

### 3.1 Fields

| Field | Meaning | Required |
|---|---|---|
| `name` | Profile identifier; the slug a seat binds to (§5.1). No global selection exists. | yes |
| `base_url` | OpenAI-compatible root, e.g. `http://127.0.0.1:8000/v1` (oMLX), `https://api.openai.com/v1` (cloud), `http://127.0.0.1:8080/v1` (llama.cpp). | for authenticated or non-default endpoints; `omlx` defaults to `http://127.0.0.1:8000/v1` |
| `api_key_ref` | Keychain generic-password item name that holds the key; resolved via `security find-generic-password -s <ref> -w`. Never a literal key. May be absent for keyless local servers. | for authenticated endpoints |
| `models` | Map of model id → `{ context_window, max_tokens }`. `context_window` is the per-model context window in tokens; `max_tokens` the output cap. | optional (empty map = a bindable profile with no models yet) |

### 3.2 Validation rules (design)

- Refuse unknown top-level or per-model keys; failures are loud and exit non-zero (TOB-6).
- Refuse duplicate profile names, and refuse a profile whose `name` field
  disagrees with its TOML table key (`[providers.omlx]` must carry
  `name = "omlx"`) — one identity per profile (qwen38, council 2026-12-04).
- Refuse a profile whose `api_key_ref` names no Keychain item at resolve/test time (not at add
  time); the failure is a plain message naming the ref, not a silent skip (TOB-2, TOB-6). A
  **keyless profile** (no `api_key_ref` at all) is valid and passes resolution with "no auth" —
  the refusal applies only to a profile that *declares* a ref the Keychain cannot resolve.
- Refuse a `base_url` without an `http(s)` scheme, or with a remote origin served over plain
  `http://` (loopback origins — `127.0.0.1`, `localhost`, `::1` — excepted; adopted A1+F1).
- Refuse an `api_key_ref` that is not origin-namespaced for the profile's origin (adopted A1+F1).
  **Namespace format:** the Keychain item is named `tob.<host>:<port>/<profile>` — e.g.
  `tob.127.0.0.1:8000/omlx`, `tob.api.openai.com:443/openai` — where `<host>:<port>` is the
  profile's effective origin and `<profile>` the profile name. The resolver derives the expected
  name from the profile's `base_url` and refuses a ref that does not match (a ref written for one
  origin cannot be resolved by a profile bound to another).

### 3.3 Origin-bound keys and the fresh-Mac seat path (design, adopted council A1+F1 / A4)

The design-batch-1 council round (Astra; Fable agreeing and extending) changed the provider design
in four places, all adopted:

- **Resolve `(origin, key)` as a pair** (A1; F1). Key and origin are resolved together, so a
  credential cannot reach a host other than the one it was issued for.
- **Bind stored keys to origin** (A1; F1). Keychain refs are origin-namespaced, and a ref is only
  resolved for the origin it names.
- **Defaults only on the built-in `omlx` profile** (A1; F1). The default base URL
  (`http://127.0.0.1:8000/v1`), the default ref (`tob.127.0.0.1:8000/omlx`, created by the
  one-time migration from the legacy `omlx-agents` item) and the legacy `OMLX_API_KEY` (status
  surface only — the provider layer never consults it as a key holder) apply only to the
  built-in `omlx` profile; every other profile must state its `base_url`
  explicitly, and carries `api_key_ref` only if it authenticates (a keyless profile states
  `base_url` and omits `api_key_ref`).
- **HTTPS off loopback** (F1). Remote origins require `https://`; `http://` is permitted only for
  loopback origins.
- **Drop the generic `TOB_API_KEY` from the key chain** (F1). It was a generalised OMLX leak; the
  chain is per-origin / per-seat now.
- **Key isolation is a convention, not a control** (F1; §9).
- **Fresh-Mac path** (A4): from a fresh Mac's provider config to a first worker, one seat-to-command
  mapping that works with `hc` absent — the mapping resolves the seat (agent runtime + model + the
  origin-bound provider) locally and launches the runtime through the seat's bound backend
  (`rune-shell` here — the Ruby rune binary; harness doc §3.2), with no Herdr / `hc` hop in the
  path.

## 4. Resolution: one model — the profile is the unit

There are no per-field precedence orders. A model-facing command resolves **exactly one
provider profile**, and the profile is an indivisible `(origin, key_ref)` pair:

1. **Seat binding** (the only mechanism): each seat names its provider profile explicitly
   (§5.1). The seat's profile supplies `base_url` and `api_key_ref` together, from one
   `[providers.<name>]` table. There is no flag, environment variable or global pointer that
   can replace either half of the pair — `--provider`, `TOB_PROVIDER`, `TOB_BASE_URL`,
   `TOB_API_KEY` and a global `tob providers use` do not exist in this design (F3 residual:
   the amended TOB-5 forbids a global selection that silently re-routes every seat).
2. **Default**: a seat with no binding resolves the built-in `omlx` profile, and only that
   profile may carry the built-in default (`http://127.0.0.1:8000/v1` +
   `tob.127.0.0.1:8000/omlx`).
3. **Legacy namespacing**: `OMLX_API_KEY` remains the omlx client's legacy env for the
   built-in `omlx` profile's *status surface only*; it is never consulted by the provider
   layer for any other profile.

**Key resolution inside the pair:** the profile's `api_key_ref` names a Keychain item in the
origin namespace `tob.<host>:<port>/<profile>` (§3.2). The origin and the key are stored and
validated together: adding or re-pointing a profile's `base_url` invalidates a stored key
binding, and a keyless profile (no `api_key_ref`) still states its `base_url` (every profile
needs an endpoint) but resolves no key at all — there is no fallthrough to any
other ref (A1+F1 residual fix: the previous per-field orders allowed URL override and key
resolution to diverge; they cannot, because they are one table row).

Design consequence: the file is the standing source of truth; a seat can only talk to the
origin its explicitly bound profile names, with that profile's key.

## 5. oMLX orchestra seats → provider profiles

| Seat (Herdr template) | tob role | Pi model id | Provider profile | Model id |
|---|---|---|---|---|
| Lead / orchestrator | `glm53-orchestrator` | `omlx/GLM-5.3-Flash-oQ4e-mtp` | `omlx` | `GLM-5.3-Flash-oQ4e-mtp` |
| Second reviewer (other family) | `glm53-reviewer` | `omlx/GLM-5.3-Flash-oQ4e-mtp` | `omlx` | `GLM-5.3-Flash-oQ4e-mtp` |
| General agent / primary reviewer / everyday chat / checker | `qwen4-worker`, `qwen4-reviewer`, `qwen4-checker` | `omlx/Qwen4-35B-A3B-oQ6e-mtp` | `omlx` | `Qwen4-35B-A3B-oQ6e-mtp` |
| Worker (intern, coding) | `bonsai-worker` | `omlx/Ternary-Bonsai-2.5-27B-mlx-2bit` | `omlx` | `Ternary-Bonsai-2.5-27B-mlx-2bit` |
| Deep reviewer (intern, review) | `bonsai-reviewer` | `omlx/Ternary-Bonsai-2.5-27B-mlx-2bit` | `omlx` | `Ternary-Bonsai-2.5-27B-mlx-2bit` |
| Writer / agent-docs | `qwen4-writer` | `omlx/Qwen4-35B-A3B-oQ6e-mtp` | `omlx` | `Qwen4-35B-A3B-oQ6e-mtp` |
| Orchestration lead | `glm53-lead` | `omlx/GLM-5.3-Flash-oQ4e-mtp` | `omlx` | `GLM-5.3-Flash-oQ4e-mtp` |

Mapping rules:

- The Herdr template stays the human-facing seat key; the pinned model id
  (`omlx/<model>`) resolves through the seat's explicitly bound provider profile to a concrete endpoint and
  context window. A seat never invents an endpoint.
- The Pi provider namespace (`omlx`, `omlx-128k`, `omlx-256k`, `omlx-512k`, `omlx-1m`) maps onto
  provider profiles: the default variant is the profile's per-model context window; the
  `omlx-<n>k` / `omlx-1m` variants are context-window experiments over the same provider and
  should be expressible as per-model context windows on a profile (design decision for the
  implementation slice).
- Orchestration invariants are unchanged and live outside the provider layer: GLM serves best
  with one request at a time; the checker runs before every human gate; the orchestrator never
  approves, writes product code, or closes a gate; an empty final message is a failed review; the
  deep reviewer reviews only code the worker did not write.

### 5.1 The Seat noun (design, adopted F2+F3)

The council's F2 finding: the missing noun was the **seat**. A seat is the unit a role launches —
which agent runtime, which model, which provider profile — and it is the noun both layers consume.

- The provider layer and the harness layer both consume the same seat object. The provider half is
  the profile in `~/.config/tob/providers.toml`; the runtime half is the Herdr template (or embedded
  runtime); the seat joins the two.
- A seat binds its provider **explicitly** (F3, against the amended TOB-5, commit `7aa2dc3`): the
  amended TOB-5 (local-first, cloud only as explicit per-seat profiles, never a silent default) is
  the recorded decision, and a seat names its provider — there is no global "providers use" that
  silently re-routes every seat.
- `spawn(name, task, cwd, options)` therefore carries the seat (or the seat's template plus task); it
  does not silently pick a model or an endpoint.
- **Fresh-Mac seat-to-command mapping, worked** (Astra delta residual A4 — it was a bullet, not a
  mapping). On a fresh supported Mac with no `hc` installed, one seat resolves and launches with
  zero Herdr in the path:

  ```text
  # ~/.config/tob/tob.toml — the one user config both layers read (seats + harnesses);
  # provider profiles live in ~/.config/tob/providers.toml (the one provider registry).
  [seats.cloud-reviewer]
  runtime  = "pi"                       # agent runtime binary
  model    = "openai/gpt-6.2"           # a model the provider actually serves
  provider = "openai"                   # explicit seat binding -> [providers.openai]
  harness  = "rune-shell"               # the adopted second backend: shell-out to the Ruby
                                        # rune binary (harness doc §3.2); no herdr in the path

  # ~/.config/tob/providers.toml
  [providers.openai]
  name        = "openai"
  base_url    = "https://api.openai.com/v1"
  api_key_ref = "tob.api.openai.com:443/openai"

  # $ tob seat run cloud-reviewer --cwd ~/Development/_tob "review PR #36 delta 2"
  #   1. resolve the seat -> provider profile (the pair): origin api.openai.com:443,
  #      key ref = tob.api.openai.com:443/openai (Keychain item; the ref form is what
  #      travels — no key is materialised)
  #   2. write the session-scoped runtime config in ~/.local/share/tob/sessions/<id>/ —
  #      a Pi models.json for this session pointing at api.openai.com with the
  #      `!security find-generic-password -s tob.api.openai.com:443/openai -w` ref form
  #      (TOB-4: no literal key on disk; never Pi's shared ~/.pi/agent/models.json,
  #      which every seat on the Mac shares and concurrent seats would race on)
  #   3. launch detached: rune-shell spawns pi with PI_CODING_AGENT_DIR set to the
  #      session directory (a path, not a secret — Pi 1.6.0 has no models-file flag; its
  #      config dir comes from PI_CODING_AGENT_DIR, default ~/.pi/agent; the env var
  #      moves Pi's WHOLE agent dir — settings.json, auth.json, AGENTS.md, extensions/,
  #      mcp.json — so tob seeds the session dir with models.json plus read-only
  #      symlinks to the shared entries; which entries get symlinks vs copies is a
  #      design decision for the implementation slice):
  #      `rune session start --name <N> -- env PI_CODING_AGENT_DIR=… pi --model
  #      openai/gpt-6.2` — **the task is NOT on argv** (harness doc §3.2: the launch
  #      turn is the session's first send); after the agent's readiness marker, tob
  #      issues `rune session send --name=<N> -- "review PR #36 delta 2"` as the first send;
  #      the launch TurnHandle is that send's settle reply; tob records PID + start
  #      time + the handle
  ```

  The chain is: seat name → seat table → provider profile (the pair) → key ref → session-scoped
  runtime config → detached process. No environment variable selects a provider or carries a key —
  the only env var in the path is `PI_CODING_AGENT_DIR`, which points at the session directory (a
  path). No global pointer exists, so the same mapping works identically on a fresh Mac (A4) and
  cannot fall back to the `omlx` defaults (the built-in profile's base URL and ref apply only to
  `omlx`, §3.3).

- Open design point (F2): the mapping above writes a **session-scoped** models.json (never the
  shared `~/.pi/agent/models.json`). Whether Pi-level convenience entries are also generated into
  the shared registry from `providers.toml` is a separate, optional nicety — decision for the
  implementation slice.

## 6. Local-rich features: feature detection with graceful skips

Design rule: every local-rich feature checks its own precondition before use and skips with
one plain line; tob never hangs on a dead local server, and never fails silently where a result
was promised.

| Feature | Precondition probe | Skip behaviour (current, to be preserved) |
|---|---|---|
| oMLX | design: `GET /health` on the server root (`http://<host>:<port>/health`; `/v1/health` returns 404 — measured) then the OpenAI-compatible `GET <base>/models` probe with the resolved key — **the `/health` pre-probe is oMLX-only; generic profiles go straight to `/models`** (council 2026-12-04) | `oMLX is not reachable at <url> (start it with: omlx start)`; exit 1 |
| ComfyUI | `GET /system_stats` | `ComfyUI isn't running at <url>; start it in the comfyui terminal`; exit 1 |
| Kokoro | venv + helper script + weights exist | plain `🔊 …` message; design adds an explicit non-zero exit where output was requested (TOB-6) |

`tob providers test <name>` probes the named profile explicitly (no "selected" profile exists —
§4): oMLX gets `GET /health` on the server root, then `GET <base>/models` with the resolved key;
it reports reachability, auth and model availability.

Council F12 (provider), adopted: the probe is the **generic OpenAI-compatible `/models` probe
without double-prefix** — `base_url` already carries the version prefix (`http://127.0.0.1:8000/v1`),
so appending `/v1/models` would double-prefix; the oMLX-specific `/v1/models/status` is not the
generic probe. Keys are held **off argv** (Keychain ref only — there is no env key holder in the provider layer and no literal argument; `tob providers key <name>` reads from stdin); on
a `401` the response body may echo a masked key, which is treated as confidential-adjacent and is
never logged or printed.

## 7. `tob providers` subcommand spec

Commands (one command per job, TOB-8):

- `tob providers list` — print configured profiles from `~/.config/tob/providers.toml`.
- `tob providers add <name> --base-url <url> --api-key-ref <ref> --model <id> --context-window <n> --max-tokens <n>` — create/update a profile and its models.
- `tob providers test <name>` — probe; exit 0 ok / 1 unreachable or unauthenticated.
- `tob providers key <name>` — store the profile's key in its origin-namespaced Keychain item,
  reading the secret from stdin (no echo); the key never touches argv, env or a config file.
- ~~`tob providers use <name>`~~ — **removed** (council F3, amended TOB-5): a global active-profile
  pointer would re-route every unbound seat at once. Seats bind profiles explicitly; there is no
  session-wide or machine-wide selection.

Swift-first sketches (design sketches only, not compiled here):

```swift
// TobKit: ProviderRegistry
public enum ProviderRegistry {
    public static func profiles() async throws -> [ProviderProfile]   // reads ~/.config/tob/providers.toml
    public static func resolve(name: String) async throws -> ProviderProfile  // by explicit seat binding only; no env or global pointer
  public static func loadFromFile(name: String) throws -> ProviderProfile  // file validation only (base_url, schema); no Keychain check — used by `providers key` before the item exists
}

public struct ProviderProfile: Codable, Sendable {
    public let name: String
    public let baseURL: URL
    public let apiKeyRef: String?
    public let models: [String: ProviderModel]   // id -> context_window / max_tokens
}

public struct ProviderModel: Codable, Sendable {
    public let contextWindow: Int
    public let maxTokens: Int
}
```

```swift
// tob: Providers (argument-parser sketch)
struct Providers: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "providers",
        abstract: "Manage OpenAI-compatible model provider profiles.",
        subcommands: [
            ProvidersList.self, ProvidersAdd.self, ProvidersTest.self, ProvidersKey.self
        ]
    )
}
```

```swift
// `tob providers key <name>` — store the profile's key WITHOUT it ever touching argv
// (F12 residual: there must be a command to store a key off argv).
struct ProvidersKey: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "key",
        abstract: "Store the named profile's API key in its origin-namespaced Keychain item.")
    @Argument(help: "Provider profile name.") var name: String
    mutating func run() throws {
        // Load the profile from providers.toml directly (base_url validation only) —
        // NOT ProviderRegistry.resolve, which refuses an api_key_ref whose Keychain
        // item is absent; this command is what creates that item on first run, so
        // calling resolve here would be circular (Astra delta round 4).
        let profile = try ProviderRegistry.loadFromFile(name: name)
        // Read the secret from stdin (no echo), never argv; derive the expected
        // item name tob.<host>:<port>/<profile> from profile.base_url; write via
        // `security add-generic-password`; refuse if the name doesn't match §3.2.
    }
}
```

```swift
// tob: ProvidersTest — probe a profile
struct ProvidersTest: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "test", abstract: "Test a provider profile.")
    @Argument(help: "Provider profile name.") var name: String
    mutating func run() async throws {
        let profile = try await ProviderRegistry.resolve(name: name)
        // oMLX: GET http://<host>:<port>/health (server root — /v1/health returns 404, measured)
        //       then GET <base>/models with Bearer <resolved key>
        // print ok / unreachable / auth-error ; throw ExitCode(1) on failure
    }
}
```

## 8. Worked examples

### 8.1 oMLX — worked example

```toml
[providers.omlx]
name = "omlx"
base_url = "http://127.0.0.1:8000/v1"
api_key_ref = "tob.127.0.0.1:8000/omlx"   # origin-namespaced (§3.2)

[providers.omlx.models]
"GLM-5.3-Flash-oQ4e-mtp" = { context_window = 262144, max_tokens = 65536 }
"Qwen3.8-27B-oQ6e-mtp" = { context_window = 262144, max_tokens = 32768 }
"Qwen4-35B-A3B-oQ6e-mtp" = { context_window = 262144, max_tokens = 32768 }
```

- `base_url = http://127.0.0.1:8000/v1`, `api_key_ref = tob.127.0.0.1:8000/omlx` — the agents'
  sub key, stored under the namespaced item. **Migration mechanism:** on first resolution, if the
  namespaced item does not exist but the legacy `omlx-agents` item does, tob creates the namespaced
  item by copying the legacy secret once and reports the copy; after that the ref resolves by its
  own name like any other. There is no permanent alias — the resolver looks up the ref's literal
  name (Fable delta round 2).
- No literal keys anywhere in the repo, docs or config.
- Orchestra seats map: `glm53-orchestrator` / `glm53-reviewer` → `omlx` / `GLM-5.3-Flash-oQ4e-mtp`;
  `qwen4-worker` / `qwen4-reviewer` / `qwen4-checker` → `omlx` / `Qwen4-35B-A3B-oQ6e-mtp`;
  `bonsai-worker` / `bonsai-reviewer` → `omlx` / `Ternary-Bonsai-2.5-27B-mlx-2bit`.
- `tob omlx status` already implements the oMLX client surface; the omlx profile's client reuses the `OmlxClient` implementation — but the status surface stays OUT of provider resolution: it is a human machine-status tool that keeps the `$OMLX_API_KEY` / Keychain `omlx` (main key) surface and its `/admin/api/usage` call; it is not a model-facing client, and agents are not expected to run it.

### 8.2 Cloud — worked example

```toml
[providers.openai]
name = "openai"
base_url = "https://api.openai.com/v1"
api_key_ref = "tob.api.openai.com:443/openai"
```

- Key-ref only; no literal keys anywhere. The ref follows the origin-namespace format (§3.2):
  `tob.<host>:<port>/<profile>` — the resolver derives that exact name from the profile's
  `base_url`, so this profile can only ever use the key stored for `api.openai.com:443`.
- The Keychain item `tob.api.openai.com:443/openai` must exist (checked at resolve/test time).
  There is no env fallback in the provider layer. Model entries are added per model id with
  their context windows when a concrete cloud model is chosen.
- Ref existence is checked at resolve/test time rather than at add time; a ref naming no
  Keychain item fails loudly there (TOB-2, TOB-6), not silently.

### 8.3 Other OpenAI-compatible endpoints (design only)

- Ollama: `http://127.0.0.1:11434/v1` (keyless local) — retired for the orchestra on
  2026-11-20, kept as a possible profile.
- llama.cpp: `http://127.0.0.1:8080/v1` (keyless local).

## 9. Security rules (design)

- `providers.toml` holds `api_key_ref` values only; literal keys never enter the file, docs or
  repo (TOB-4). A declared ref that the Keychain cannot resolve fails loudly; a keyless profile (no `api_key_ref`) is valid (§3.2).
- Refs resolve via the macOS Keychain (`security find-generic-password -s <ref> -w`).
- Never print a key; `--redact` proposed for records in the implementation slice; never call
  `/admin/api/*`; agents use sub keys and cannot read the main key.
- **Key isolation is a convention, not a control** (adopted F1): agents use sub keys and cannot read
  the main key is an operational convention (the same human can call
  `security find-generic-password` directly), enforced via Keychain access control and origin-bound
  refs — not a technical boundary. Design accordingly; do not cite it as one.
- Surface split: model-facing orchestration resolves through the seat's bound provider profile
  (agents' sub key); `tob omlx status` does not — it is a human machine-status tool that keeps
  the main-key (`$OMLX_API_KEY` / Keychain `omlx`) admin surface, explicitly out of provider
  resolution; it is a machine-status tool, not a model client, and agents are not expected to
  run it.

## 10. Open questions and rejected choices

- **Rejected:** hard-coding oMLX-only wiring in the orchestra (the status quo) as the end state;
  the provider layer replaces it for model-facing commands.
- **Rejected:** inline keys in `providers.toml` (TOB-4); refs only.
- **Resolved:** no global provider selection exists (amended TOB-5; council F3). The former open
  question (pointer file vs env) is moot.
- **Open:** whether context-window variants become first-class profiles or stay Pi-level.
- **Open:** which cloud providers are in scope for the implementation slice (design is
  endpoint-agnostic: any OpenAI-compatible base URL).
- **Open:** secret resolution is macOS Keychain in this slice; extension point: pluggable secret
  backend (Keychain | libsecret | keyless/local-endpoint mode) or a `secret_backend` profile field, so
  the public-tob path has a seam.

## 11. Handoff summary

Design delivered at `docs/DESIGN-provider-layer.md` for quest **q-11** subquest **q-11-1**
(tob issue 34). It specifies the `providers.toml` schema (`name`, `base_url`, `api_key_ref`,
per-model context windows), the seat-binding resolution model (§4 — the profile as an
indivisible `(origin, key_ref)` pair; no env override, no global selection), the
oMLX orchestra seat → provider profile mapping, local-rich feature detection with graceful
skips (oMLX, ComfyUI, Kokoro), and the `tob providers list/add/test/key` subcommand spec with
Swift-first sketches, including a worked oMLX example (`base_url http://127.0.0.1:8000/v1`,
`api_key_ref tob.127.0.0.1:8000/omlx`) and a cloud example (key-ref only, no literal keys).

**Next slice:** implement the provider registry and the `tob providers` commands in Swift
(`Sources/` / `Sources/tob/`), reusing the existing oMLX client shape; no product code in this
change.

**Fix round (2026-11-24, design batch 1 council):** the provider design was corrected from the
council findings — origin-bound `(origin, key)` resolution (A1+F1), the fresh-Mac seat-to-command
path (A4), the seat noun with explicit provider binding (F2+F3, citing the amended TOB-5 / `7aa2dc3`),
and the generic `/models` probe, off-argv keys and 401 masked-key caution (F12). No product code
changed.

## 12. First implementation slice (Fable r7, 2026-11-27; council round 2026-12-04)

The first implementation change is 0.3.2-sized and ships exactly:

- `ProviderRegistry` — read + validate `providers.toml` and resolve **by
  explicit profile name only** (`resolve(name:)`); the §4 seat-binding
  fallback (seat binding → built-in `omlx` default) is NOT in this slice —
  there is no seat runtime consumer yet (Fable r7 §5.1 machinery is a later
  slice), and pulling it in now would drag the harness in with it (grok,
  council 2026-12-04, blocking 1).
- `tob providers list` — profiles with base URLs, key refs (never the keys)
  and model counts. **`list` never touches the Keychain and never resolves
  keys** — it is read-only over the config file (qwen38, council 2026-12-04).
  A missing or unparseable `providers.toml` is a loud plain-message refusal
  (TOB-6), except that the absence of the file with the built-in `omlx`
  profile expected by `test omlx` is itself the loud refusal: there is **no
  silent built-in fallback** — if `providers.toml` is missing, unparseable,
  or lacks the named profile, resolve fails with a plain message naming what
  is missing (grok should 6, glm53 should 3, council 2026-12-04).
- `tob providers test <name>` — the generic probe of §6: `GET <base>/models`
  with the resolved key (or **no `Authorization` header for a keyless
  profile** — some keyless servers reject an empty Bearer; glm53, council
  2026-12-04). The oMLX `/health` pre-probe runs **only for the built-in
  `omlx` profile** — running it for every profile fails Ollama, llama.cpp and
  cloud endpoints, which have no `/health` on the server root (grok, council
  2026-12-04, blocking 2). "Ok" means: every probe request returned 2xx **and
  the `/models` response lists every model id in the profile's `models` map**
  (availability, not just reachability); exit 0 ok / 1 unreachable,
  unauthenticated, or a model id missing.

**Probe hard rules (all council 2026-12-04):**

- **Timeout:** both the pre-probe and the `/models` request carry a 5-second
  connect+read timeout (the ComfyUI probe precedent, `TC-image-comfyui-status-live-shape`);
  `tob never hangs` is a spec, not a goal (grok blocking 2, glm53 should 1,
  qwen38 should 3).
- **Cross-origin redirects are refused** (grok, council 2026-12-04, blocking
  4): URLSession follows redirects by default and would replay the Bearer
  token on the redirect target — a credential must never reach a host other
  than the origin it was issued for (§3.3). The probe's URL session refuses
  any cross-origin redirect (same scheme+host+port) and reports the refusal
  as a plain failure.
- **A 401 body is never logged or printed** (§6 already pins this; the probe
  reports "unauthenticated" without echoing the body).

**Additive cutover statement (grok should 5, qwen38 should 2):** in this
slice `providers.toml` is **additive** — the shared `~/.pi/agent/models.json`
registry remains authoritative for existing seats (pi and `hc run --template`
resolve `omlx/...` models through it today), `tob omlx status` keeps
`Omlx.swift` + `OMLX_API_KEY` + the main-key `/admin` surface unchanged, and
**no Herdr template is rebound** in this slice. Seat rebinding, session-scoped
models.json generation, and template rebinding are later slices.

**Explicitly deferred (name them so §5/§5.1/§6 niceties are not implemented
by accident — grok should 7, qwen38 should 1, glm53 should 2):**
`providers add`, `providers key`, the one-time legacy `omlx-agents`
copy-on-resolve (resolve fails loud when the namespaced Keychain item is
missing — the copy moves to a later slice with `providers key`), ComfyUI and
Kokoro rows of §6, context-window variants, session-scoped models.json
generation, the Pi-agent-dir symlink question, cloud worked examples beyond
the default profile, and the §10 open questions. Schema seam note (glm53 nit
4, qwen38 should 4): headers, query params and per-model endpoint overrides
are deferred additively — §3.2's unknown-key refusal means adding them later
is a schema-version change, and that is accepted and written down here.

Tests use a URLProtocol-level fake — no live server, no mock server process.
The fake injects the key resolver too (the secret seam §10 open question
stays deferred): a real `security` shell-out is not URLProtocol-visible
(grok blocking 3), so `ProviderRegistry` takes an injectable key resolver
defaulting to the Keychain one, and tests inject a stub. The test never
prints a key (§6 401 rule).
