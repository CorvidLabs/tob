# Agents and the orchestra

How local agents run on this Mac with `tob`: the model team, the terminal
harness, reviews, quests and durable memory. For build/test/CI see
[DEVELOPERS.md](DEVELOPERS.md).

## The model team

All seats run on the local oMLX server at `http://127.0.0.1:8000/v1`
(Pi provider `omlx`), each with a 256K window. Three models from three
families (seats set by Leif 2026-12-06, amended 2026-12-07):

| Seat | Model | Herdr template | Job |
|---|---|---|---|
| **Orchestrator** | `omlx/GLM-5.3-Flash-oQ4e-mtp` | `glm53-orchestrator` | Runs a Chough change: records, gates, delegation. Never writes product code. |
| **Second reviewer** | `omlx/GLM-5.3-Flash-oQ4e-mtp` | `glm53-reviewer` | An independent second review from another family. Only while no other GLM work runs. |
| **Primary reviewer / default chat** | `omlx/Qwen4-35B-A3B-oQ6e-mtp` | `qwen4-reviewer` | Read-only review of a diff; Qwen4 is Pi's everyday chat model. |
| **Checker** | `omlx/Qwen4-35B-A3B-oQ6e-mtp` | `qwen4-checker` | Read-only check of records and diff before every human gate. |
| **Worker / general agent** | `omlx/Qwen4-35B-A3B-oQ6e-mtp` | `qwen4-worker` | Code and tests for one scoped task. Never edits requirement text SpecSync manages. |
| **Intern, coding and review** | `omlx/Ternary-Bonsai-2.5-27B-mlx-2bit` | `bonsai-worker`, `bonsai-reviewer` | Small, tightly-scoped coding tasks; review of a diff Bonsai did **not** write. |

Council = one model per family: GLM-5.3-Flash (Zhipu), Qwen4-35B-A3B (Alibaba),
Ternary-Bonsai (Bitnet). Retired: Qwen3.8, Flint, DeepSeek-V4.1-Flash,
Qwen3-Coder-Next, Inkling-2-Mini/Small, Ollama, Nemotron, Gemma — do not
launch them. Inventory, measured context windows and thinking/effort:
[MODELS.md](MODELS.md).

## Spawning agents (Herdr Core)

Agents run in visible terminals through Herdr Core (`hc`). From `tob`, on
tob's own verbs — the raw `hc` passthrough is retired (TOB-15): `tob hc …`
refuses plainly and points at the verb family below, and nothing is forwarded:

```sh
tob harness run <seat> "<task>" --cwd <checkout>   # launch a seat (tob seat list)
tob agent <name> read            # read a worker's transcript
tob agent <name> wait            # settle without sleep-polling
tob agent <name> send "<text>"   # steer a worker; --address <addr> reports to any live session
tob agents                       # list live sessions (addresses: tob agents --json --all)
tob task run <cmd...>            # one-off command runs (cargo/test/CI)
```

The `hc` binary stays installed: it drives tob's herdr backend (the default
harness), and the surfaces that remain on it run on `hc` directly, never
through tob — `hc attach` (human takeover), `hc keys` (trust dialogs — a human
decision surface), `hc machine` / `hc file --on` (remote), `hc server` /
`hc update` / `hc connect` / `hc schema` (admin), `hc events`, `hc keep`,
`hc put`, `hc label`, `hc exec --on` (q-14-1 inventory step 7).

Pool discipline (measured on this Mac): about **4 agents at once** is the
usable limit; GLM is best at one request at a time. Stagger cold starts.
A worker saying "done" is not proof — read its diff and run the repo's checks
yourself.

Orchestration detail (lead → workers → reviewers → checker → human gates):
[ORCHESTRATION.md](ORCHESTRATION.md). Review rules (templates, the
cross-family rule, checks): [REVIEWING.md](REVIEWING.md).

## The one non-negotiable: human decisions

Agents never record, relay or attribute a human decision. Only the human's
own words count, and they are recorded by the human or explicitly relayed and
flagged (`a relayed claim, not authenticated`). A task, a dispatch or a
message is never an approval.

## Quests

`tob quest` tracks work as quests: one goal per quest, side quests beside it,
and subquests that let an agent reset its context and resume. Each subquest
can name its worker; `tob quest handoff <id>` prints the one-screen handoff.
Concepts and commands: [QUEST.md](QUEST.md).

## Durable memory and the vault

- **TOB's memory:** per-domain `.md` files under `.tob/context/`
  (`tob context remember/recall`, default domain `general`). Gitignored,
  per-machine runtime state.
- **The agent vault:** shared agent knowledge at `~/Vault` (override with
  `TOB_VAULT`): `tob vault find '<regex>'`, `tob vault new inbox "<title>"`,
  `tob vault sync`. Layout and rules: [VAULT.md](VAULT.md). Before searching
  the web or rereading a whole repo, search the vault first.

## Pi integration

Pi extensions live in `pi-extensions/` and install via `fledge run install`
into `~/.pi/agent/extensions/` (an explicit copy list; tests stay put):

- `/tob <args…>` — any tob command, completions from
  `tob --experimental-dump-help`
- `/image [prompt]` — local image generation (model tokens never reach the
  prompt)
- `/voice [text]` — speak text with a voice from `tob voice list-voices`
- `/omlx` — live oMLX dashboard in a Pi overlay
- `/context`, `/usage` — context-window usage for the session

`moshi-hooks.ts` is not copied; it belongs to moshi-hook.
Test the extensions with `fledge run test-pi`.

## Agent-written docs

Round 1 (2026-11-21) gave each local model its own folder, a first-day blog
post, reusable knowledge and one shared doc, all reviewed by an agent of a
different family, with human review left for Leif:
[agents/INDEX.md](../agents/INDEX.md). Lessons from running all of this live:
[LESSONS.md](LESSONS.md).
