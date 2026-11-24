---
title: "Provider layer design — any OpenAI-compatible AI endpoint as a provider profile"
date: 2026-11-24
author_model: omlx/flint-oQ4e
family: Recursive
role: worker / designer
kind: design
tags: [provider-layer, omlx, design, quest-q-11, tob-issue-34]
sources: [quest q-11, subquest q-11-1, tob issue 34, docs/OMLX.md, docs/MODELS.md, docs/ORCHESTRATION.md, docs/COMFYUI.md, ~/.pi/agent/models.json, Sources/TobKit/Omlx.swift, Sources/tob/Tob.swift]
agent_review: pending
human_review: pending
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
   `qwen38-checker` → `omlx/Qwen3.8-27B-oQ6e-mtp`, `flint-worker` → `omlx/flint-oQ4e`, and so on.

The provider layer therefore answers: *any OpenAI-compatible AI endpoint as a provider
profile* — oMLX, Ollama, llama.cpp, cloud — represented uniformly, selected predictably, and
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
        { "id": "flint-oQ4e", "contextWindow": 262144, "maxTokens": 65536, ... },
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
api_key_ref = "omlx-agents"   # Keychain generic-password item; resolved with `security find-generic-password -s omlx-agents -w`

[providers.omlx.models]
"GLM-5.3-Flash-oQ4e-mtp" = { context_window = 262144, max_tokens = 65536 }
"Qwen3.8-27B-oQ6e-mtp" = { context_window = 262144, max_tokens = 32768 }
"flint-oQ4e" = { context_window = 262144, max_tokens = 65536 }
```

### 3.1 Fields

| Field | Meaning | Required |
|---|---|---|
| `name` | Profile identifier; the slug used by `tob providers use`, `--provider`, and env `TOB_PROVIDER`. | yes |
| `base_url` | OpenAI-compatible root, e.g. `http://127.0.0.1:8000/v1` (oMLX), `https://api.openai.com/v1` (cloud), `http://127.0.0.1:8080/v1` (llama.cpp). | for authenticated or non-default endpoints; `omlx` defaults to `http://127.0.0.1:8000/v1` |
| `api_key_ref` | Keychain generic-password item name that holds the key; resolved via `security find-generic-password -s <ref> -w`. Never a literal key. May be absent for keyless local servers. | for authenticated endpoints |
| `models` | Map of model id → `{ context_window, max_tokens }`. `context_window` is the per-model context window in tokens; `max_tokens` the output cap. | optional (empty map = selectable profile with no models yet) |

### 3.2 Validation rules (design)

- Refuse unknown top-level or per-model keys; failures are loud and exit non-zero (TOB-6).
- Refuse duplicate profile names.
- Refuse a profile whose `api_key_ref` names no Keychain item at resolve/test time (not at add
  time); the failure is a plain message naming the ref, not a silent skip (TOB-2, TOB-6).
- Refuse a `base_url` without an `http(s)` scheme, or with a remote origin served over plain
  `http://` (loopback origins — `127.0.0.1`, `localhost`, `::1` — excepted; adopted A1+F1).
- Refuse an `api_key_ref` that is not origin-namespaced for the profile's origin (adopted A1+F1).

### 3.3 Origin-bound keys and the fresh-Mac seat path (design, adopted council A1+F1 / A4)

The design-batch-1 council round (Astra; Fable agreeing and extending) changed the provider design
in four places, all adopted:

- **Resolve `(origin, key)` as a pair** (A1; F1). Key and origin are resolved together, so a
  credential cannot reach a host other than the one it was issued for.
- **Bind stored keys to origin** (A1; F1). Keychain refs are origin-namespaced, and a ref is only
  resolved for the origin it names.
- **Defaults only on the built-in `omlx` profile** (A1; F1). The default base URL / key / provider
  apply only while the selected profile is the built-in `omlx` profile; every other origin requires
  an explicit profile.
- **HTTPS off loopback** (F1). Remote origins require `https://`; `http://` is permitted only for
  loopback origins.
- **Drop the generic `TOB_API_KEY` from the key chain** (F1). It was a generalised OMLX leak; the
  chain is per-origin / per-seat now.
- **Key isolation is a convention, not a control** (F1; §9).
- **Fresh-Mac path** (A4): from a fresh Mac's provider config to a first worker, one seat-to-command
  mapping that works with `hc` absent — the mapping resolves the seat (agent runtime + model + the
  origin-bound provider) locally and launches the runtime directly, with no Herdr / `hc` hop in the
  path.

## 4. Precedence rules

Resolution order for a model-facing tob command, one total order per field; there is no single
global ranking across fields.

1. **Provider name** — flag (`--provider <name>`) > `TOB_PROVIDER` > file
   (`[providers.<name>]` in `~/.config/tob/providers.toml`) > default (`omlx`).
2. **Base URL** — flag (`--base-url <url>`) / `TOB_BASE_URL` > profile
   (`[providers.<name>].base_url`) > default (`http://127.0.0.1:8000/v1`).
3. **Key** — per-origin / per-seat sources: flag > per-origin env (`TOB_<ORIGIN>_API_KEY`) >
   profile (`[providers.<name>].api_key_ref`) > built-in default ref (`omlx-agents`, only while the
   selected profile is the built-in `omlx` profile). The generic `TOB_API_KEY` is dropped from the
   chain (adopted A1+F1); the legacy `OMLX_API_KEY` is scoped to the `omlx` profile only and never
   enters the generic key chain, so it is not resolved when another provider is selected.

Within a field, the highest-ranked source that is set wins.

Design consequence: the file is the standing source of truth for Leif's machine; env and
flags are per-session escapes.

## 5. oMLX orchestra seats → provider profiles

| Seat (Herdr template) | tob role | Pi model id | Provider profile | Model id |
|---|---|---|---|---|
| Lead / orchestrator | `glm53-orchestrator` | `omlx/GLM-5.3-Flash-oQ4e-mtp` | `omlx` | `GLM-5.3-Flash-oQ4e-mtp` |
| Second reviewer (other family) | `glm53-reviewer` | `omlx/GLM-5.3-Flash-oQ4e-mtp` | `omlx` | `GLM-5.3-Flash-oQ4e-mtp` |
| Primary reviewer / everyday chat / checker | `qwen38-reviewer`, `qwen38-checker` | `omlx/Qwen3.8-27B-oQ6e-mtp` | `omlx` | `Qwen3.8-27B-oQ6e-mtp` |
| Worker | `flint-worker` | `omlx/flint-oQ4e` | `omlx` | `flint-oQ4e` |
| Deep reviewer | `flint-reviewer` | `omlx/flint-oQ4e` | `omlx` | `flint-oQ4e` |
| Writer / agent-docs | `flint-writer`, `qwen38-writer` | `omlx/flint-oQ4e`, `omlx/Qwen3.8-27B-oQ6e-mtp` | `omlx` | `flint-oQ4e`, `Qwen3.8-27B-oQ6e-mtp` |
| Orchestration lead | `glm53-lead` | `omlx/GLM-5.3-Flash-oQ4e-mtp` | `omlx` | `GLM-5.3-Flash-oQ4e-mtp` |

Mapping rules:

- The Herdr template stays the human-facing seat key; the pinned model id
  (`omlx/<model>`) resolves through the selected provider profile to a concrete endpoint and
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
- Open design point (F2): generate Pi's `~/.pi/agent/models.json` provider entries from
  `providers.toml`, or drop the separate registry idea. Decision for the implementation slice.

## 6. Local-rich features: feature detection with graceful skips

Design rule: every local-rich feature checks its own precondition before use and skips with
one plain line; tob never hangs on a dead local server, and never fails silently where a result
was promised.

| Feature | Precondition probe | Skip behaviour (current, to be preserved) |
|---|---|---|
| oMLX | design: `GET /health` then the generic OpenAI-compatible `GET <base>/models` probe with the resolved key (for `tob providers test`) | `oMLX is not reachable at <url> (start it with: omlx start)`; exit 1 |
| ComfyUI | `GET /system_stats` | `ComfyUI isn't running at <url>; start it in the comfyui terminal`; exit 1 |
| Kokoro | venv + helper script + weights exist | plain `🔊 …` message; design adds an explicit non-zero exit where output was requested (TOB-6) |

The provider layer adds `tob providers test <name>`, which probes the selected profile the
same way (oMLX: `GET /health` then the generic `GET <base>/models` probe with the resolved key) and
reports reachability, auth and model availability.

Council F12 (provider), adopted: the probe is the **generic OpenAI-compatible `/models` probe
without double-prefix** — `base_url` already carries the version prefix (`http://127.0.0.1:8000/v1`),
so appending `/v1/models` would double-prefix; the oMLX-specific `/v1/models/status` is not the
generic probe. Keys are held **off argv** (Keychain ref / per-seat env, never a literal argument); on
a `401` the response body may echo a masked key, which is treated as confidential-adjacent and is
never logged or printed.

## 7. `tob providers` subcommand spec

Commands (one command per job, TOB-8):

- `tob providers list` — print configured profiles from `~/.config/tob/providers.toml`.
- `tob providers add <name> --base-url <url> --api-key-ref <ref> --model <id> --context-window <n> --max-tokens <n>` — create/update a profile and its models.
- `tob providers test <name>` — probe; exit 0 ok / 1 unreachable or unauthenticated.
- `tob providers use <name>` — select the active profile (implementation: pointer file or
  `TOB_PROVIDER`; design decision for the slice).

Swift-first sketches (design sketches only, not compiled here):

```swift
// TobKit: ProviderRegistry
public enum ProviderRegistry {
    public static func profiles() async throws -> [ProviderProfile]   // reads ~/.config/tob/providers.toml
    public static func resolve(name: String?) async throws -> ProviderProfile  // explicit > TOB_PROVIDER > file > default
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
            ProvidersList.self, ProvidersAdd.self, ProvidersTest.self, ProvidersUse.self
        ]
    )
}
```

```swift
// tob: ProvidersTest — probe a profile
struct ProvidersTest: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "test", abstract: "Test a provider profile.")
    @Argument(help: "Provider profile name.") var name: String
    mutating func run() async throws {
        let profile = try await ProviderRegistry.resolve(name: name)
        // GET <base>/health ; GET <base>/models with Bearer <resolved key>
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
api_key_ref = "omlx-agents"

[providers.omlx.models]
"GLM-5.3-Flash-oQ4e-mtp" = { context_window = 262144, max_tokens = 65536 }
"Qwen3.8-27B-oQ6e-mtp" = { context_window = 262144, max_tokens = 32768 }
"flint-oQ4e" = { context_window = 262144, max_tokens = 65536 }
```

- `base_url = http://127.0.0.1:8000/v1`, `api_key_ref = omlx-agents` — the agents' sub key.
- No literal keys anywhere in the repo, docs or config.
- Orchestra seats map: `glm53-orchestrator` / `glm53-reviewer` → `omlx` / `GLM-5.3-Flash-oQ4e-mtp`;
  `qwen38-checker` / `qwen38-reviewer` → `omlx` / `Qwen3.8-27B-oQ6e-mtp`; `flint-worker` /
  `flint-reviewer` → `omlx` / `flint-oQ4e`.
- `tob omlx status` already implements the oMLX client surface; the omlx profile's client reuses the `OmlxClient` implementation — but the status surface stays OUT of provider resolution: it is a human machine-status tool that keeps the `$OMLX_API_KEY` / Keychain `omlx` (main key) surface and its `/admin/api/usage` call; it is not a model-facing client, and agents are not expected to run it.

### 8.2 Cloud — worked example

```toml
[providers.openai]
name = "openai"
base_url = "https://api.openai.com/v1"
api_key_ref = "openai-agents"
```

- Key-ref only; no literal keys anywhere.
- The key lives in the Keychain item named by the ref (`openai-agents`), or in the per-origin
  env (`TOB_<ORIGIN>_API_KEY`). Model entries are added per model id with their context windows when a
  concrete cloud model is chosen.
- Ref existence is checked at resolve/test time rather than at add time; a ref naming no
  Keychain item fails loudly there (TOB-2, TOB-6), not silently.

### 8.3 Other OpenAI-compatible endpoints (design only)

- Ollama: `http://127.0.0.1:11434/v1` (keyless local) — retired for the orchestra on
  2026-11-20, kept as a possible profile.
- llama.cpp: `http://127.0.0.1:8080/v1` (keyless local).

## 9. Security rules (design)

- `providers.toml` holds `api_key_ref` values only; literal keys never enter the file, docs or
  repo (TOB-4). Missing or unresolvable refs fail loudly.
- Refs resolve via the macOS Keychain (`security find-generic-password -s <ref> -w`).
- Never print a key; `--redact` proposed for records in the implementation slice; never call
  `/admin/api/*`; agents use sub keys and cannot read the main key.
- **Key isolation is a convention, not a control** (adopted F1): agents use sub keys and cannot read
  the main key is an operational convention (the same human can call
  `security find-generic-password` directly), enforced via Keychain access control and origin-bound
  refs — not a technical boundary. Design accordingly; do not cite it as one.
- Surface split: model-facing orchestration resolves through the selected provider profile
  (agents' sub key); `tob omlx status` does not — it is a human machine-status tool that keeps
  the main-key (`$OMLX_API_KEY` / Keychain `omlx`) admin surface, explicitly out of provider
  resolution; it is a machine-status tool, not a model client, and agents are not expected to
  run it.

## 10. Open questions and rejected choices

- **Rejected:** hard-coding oMLX-only wiring in the orchestra (the status quo) as the end state;
  the provider layer replaces it for model-facing commands.
- **Rejected:** inline keys in `providers.toml` (TOB-4); refs only.
- **Open:** the pointer mechanism behind `tob providers use` (pointer file vs env).
- **Open:** whether context-window variants become first-class profiles or stay Pi-level.
- **Open:** which cloud providers are in scope for the implementation slice (design is
  endpoint-agnostic: any OpenAI-compatible base URL).
- **Open:** secret resolution is macOS Keychain in this slice; extension point: pluggable secret
  backend (Keychain | libsecret | keyless/local-endpoint mode) or a `secret_backend` profile field, so
  the public-tob path has a seam.

## 11. Handoff summary

Design delivered at `docs/DESIGN-provider-layer.md` for quest **q-11** subquest **q-11-1**
(tob issue 34). It specifies the `providers.toml` schema (`name`, `base_url`, `api_key_ref`,
per-model context windows), the precedence rules (one total order per field; env as a
deliberate per-session override), the
oMLX orchestra seat → provider profile mapping, local-rich feature detection with graceful
skips (oMLX, ComfyUI, Kokoro), and the `tob providers list/add/test/use` subcommand spec with
Swift-first sketches, including a worked oMLX example (`base_url http://127.0.0.1:8000/v1`,
`api_key_ref omlx-agents`) and a cloud example (key-ref only, no literal keys).

**Next slice:** implement the provider registry and the `tob providers` commands in Swift
(`Sources/` / `Sources/tob/`), reusing the existing oMLX client shape; no product code in this
change.

**Fix round (2026-11-24, design batch 1 council):** the provider design was corrected from the
council findings — origin-bound `(origin, key)` resolution (A1+F1), the fresh-Mac seat-to-command
path (A4), the seat noun with explicit provider binding (F2+F3, citing the amended TOB-5 / `7aa2dc3`),
and the generic `/models` probe, off-argv keys and 401 masked-key caution (F12). No product code
changed.
