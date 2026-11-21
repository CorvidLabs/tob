# The Quest System — investigation + design

**Status:** read-only investigation + proposal. No tracked code was changed, nothing
was committed or pushed. This file is a new, untracked deliverable in `research/`
(the other `research/*.md` briefs are tracked; this one is not yet).

**Scope of the search.** I searched only the `main` branch of this checkout
(`~/Development/_tob`, remote `0xLeif/local-tools`). Per this machine's house rules
I did **not** read other branches, worktrees, or other agents' checkouts
(`git log --all`, `git show <other-branch>`, etc. were not run). All citations are
`file:line` in this checkout.

---

## TL;DR

1. **There is no quest / side-quest / sub-quest system today.** "side quest" exists
   only as a prose label in three `research/*.md` briefs, and "subagent" exists only
   as prose (a `hc`-run terminal, and the reminder that "Pi's subagent package is
   off"). There is no data shape, no command, no record. **But the three raw
   ingredients already exist** and compose into a hierarchy almost for free:
   - **`hc` (Herdr Core)** terminal tree: `--parent`, `--label k=v`, `--name`,
     `--children`, `--outlive-parent`. This *is* a parent/child agent tree.
   - **`chough`** sessions + `inbox`: `session new/use/list/close/shelve` keyed by
     "objective or native change", and `chough inbox` = "create-only inbox entries for
     subagents, folded into the active session" (DRIVE-3).
   - **`hi`** criterion files: permanent IDs in families `DRIVE / FLOW / LIFE / KNOW`,
     which are exactly the "criteria / deliverable" a quest needs.
2. **Knowledge, indexing, and folders are real and well-shaped.** The vault layer
   (`Obsidian.swift`), the per-domain memory (`.tob/context/`), and the workspace
   dashboard (`projects`/`status`) are the pieces a quest system would report *into*.
3. **Naming is the biggest loose end.** Four different names for one thing: folder
   `_tob`, Swift package `LocalTools`, product/binary `tob`, GitHub repo
   `0xLeif/local-tools`, CI job "Checkout LocalTools" (but checks out `path: tob`).
   Recommendation: keep the **binary `tob`** (it is the anchor at
   `~/.local/bin/tob`), rename the **repo → `tob`** and the **package → `Tob`**,
   and leave the folder as `_tob` (or rename it last, in one coordinated step).
4. **`fledge.toml` is stale.** It still forwards `tob chough / tob specsync / tob hi`
   (lines 42, 46, 58), but commit `823b280` removed those passthroughs — `main.swift`
   no longer has them. Fix the file, not the binary.

---

## 1. Quest / side-quest / subagent delegation

### 1a. What exists today

**No structured system.** Confirmed by full-repo search:

- `tob` has **no** `quest`/`side-quest`/`subagent` subcommand. The complete
  subcommand list (`Sources/tob/main.swift:8-32`, and each `commandName:` at
  38, 89, 140, 188, 203, 240, 306, 372, 412, 542, 579, 603, 628, 665, 798,
  808, 878, 912, 922, 952, 972, 993, 1084) is:
  `env, doctor, notes, state, log, projects, status, context(show/remember/recall/
  list-domains/search), guide, image(generate/list-models), voice(speak/list-voices/
  download/generate), hc`.
- "side quest" is **prose only**, in three briefs:
  - `research/android-sidequest.md:1` (title) and `:4` ("Research / planning
    deliverable (side quest)"), `:165` (deliverable path).
  - `research/voice-models.md:4`, `:12`, `:193`.
  - `research/image-gen.md:4`, `:12`.
  These briefs are *the only* place "side quest" means anything. They describe
  research an agent does, and their "Deliverable location" is a file on disk — not a
  record the toolkit understands.
- "subagent" is **prose only**:
  - `research/{image-gen,voice-models,android-sidequest}.md:6` — authorship line
    "Prepared by an AI research subagent…".
  - `herdr-templates/nemotron-orchestrator.md:29` and `Sources/tob/main.swift:767`
    — "Pi's subagent package is off/uninstalled. Do not call a `subagent` tool."
    i.e. **there is no subagent tool in this harness at all**; delegation is done by
    running a `hc` terminal.

**The three raw ingredients that *do* exist** (these are what a quest system must
reuse, not reinvent):

1. **`hc` (Herdr Core) terminal tree** — the runtime for an agent tree.
   From `~/.local/bin/hc --help` and `hc run --help`:
   - `hc run <template|cmd> [task] [--name N] [--cwd DIR] [--on M]
     [--label K=V …] [--parent P] [--no-parent] [--outlive-parent] [--rm] [--bg]
     [--keep] [--timeout T]`.
   - `--parent <P>`: *"Parent terminal (default: the terminal it is started from)."*
     This **already is a parent/child relationship** between agents.
   - `--label <K name="V">` (repeatable) + `hc label <t> k=v…` + `hc events` (follow
     changes live): a place to tag a terminal with `quest=<id> kind=<…>`.
   - `--name <NAME>`: unique live-terminal handle (1-32 of `a-z 0-9 - _`).
   - `hc wait <t> [--children] [--output X]`: the join — wait for children to stop.
   - `hc send/keys/interrupt/put/read/get/kill/rm`: talk to / manage the child.
   `hc` is wired into `tob` already: `tob hc …` forwards unchanged
   (`Sources/tob/main.swift:1066-1090`; client `Sources/TobKit/Hc.swift`).
2. **`chough` sessions + inbox** — the lifecycle + the subagent-observation channel.
   `~/.local/bin/chough session --help`: *"Sessions per objective or native change:
   new, use, list, close, shelve."* And `chough inbox`: *"Create-only inbox entries
   for subagents, folded into the active session"* — this is the append-only
   parent↔subagent channel that DRIVE-3 asked for. `chough` is a thin shell client in
   `tob` (`Sources/TobKit/Chough.swift`, `Sources/tob/main.swift:89-137` for
   `doctor`, and the dashboard in `status`/`context`).
3. **`hi` criterion files** — the "criteria / deliverable" vocabulary.
   `hi` (v0.8.0, `/opt/homebrew/bin/hi`) manages `hi/<family>.md` files with
   permanent IDs in families `DRIVE / FLOW / LIFE / KNOW`
   (e.g. `~/Development/CorvidLabs/chough/hi/knowledge.md` front matter
   `families: [KNOW]`, criteria `- **KNOW-1**  <text>. Source: …`). The orchestrator
   template requires a quest's criteria to be *existing* HI ids:
   `herdr-templates/nemotron-orchestrator.md:20` ("A new case's criteria list must
   be non-empty existing HI ids. `chough cases check` must exit 0 … Do not invent an
   id"). `tob` reads/writes these as plain markdown
   (`Sources/TobKit/HumanIntent.swift`, `hi/` default `CorvidLabs/chough/hi`).

**Bottom line for item 1:** the delegation *mechanism* exists (hc tree + chough
session + hi criteria). What is missing is a **thin, human-readable index on top of
them** that names the three tiers and stores a small record per quest. That is the
whole design.

### 1b. Design proposal — a minimal, real quest hierarchy

**Core idea:** a quest is a *named node in the hc terminal tree* plus a *small
markdown record* that points at the chough session and the HI criteria that already
own the work. It is a **pointer, not a second ledger** — this is exactly the
KIND-1 principle the machine already follows for its knowledge directory
(`chough/hi/knowledge.md`, KNOW-3: *"The knowledge directory is never a second
ledger … it points to HI, SpecSync archives … instead of restating their current
state"*). A quest record does the same: it points at a chough session and at HI ids;
it never copies their state.

**Three tiers, mapped to existing machinery:**

| Tier | Meaning (user's words) | Runtime | Lifecycle owner | Criteria |
|---|---|---|---|---|
| **quest** | an agent's main goal; the root of a tree | root `hc` terminal (`--no-parent` or a top-level `--parent`) | a **chough session** (`chough session new <id>`); opens the scope gate | non-empty existing HI ids |
| **sub-quest** | *bigger* delegation; may itself spawn children | a nested `hc` terminal (`--parent <quest>`), its own `chough session` | chough session; can open its own scope gate | its own HI ids |
| **side-quest** | *small* task an agent takes on itself; a leaf | one `hc` terminal (`--label kind=sidequest`), **no chough session** | none; just reports back | optional, usually none |

This matches what already happens: the three `research/*.md` "side quests" are
exactly leaf `hc`-run research terminals that report a file path. Promoting a
side-quest to a sub-quest is "give it a `chough session` + HI criteria + the right
to spawn children."

**Data shape (one record per quest).** Keep it tiny and git-ignored, per-machine,
under `.tob/` (already ignored — `gitignore:6`). Suggested path
`.tob/quests/<id>.md`, front matter only (human + agent readable, no new binary
format — this machine's whole kit is markdown-on-disk):

```
id: q-294                 # short, stable, like a chough change id (see template :17)
kind: quest | subquest | sidequest
parent: q-290             # null for a top-level quest; the nesting edge
owner: nemotron-orchestrator   # agent/template that OWNS the goal
assignee: flint-worker              # agent that DOES it (== owner for a subagent)
hc: t7                        # the live hc terminal (or the tree root's name)
checkout: ~/Development/_worktrees/294   # one checkout per quest (house rule)
state: open | running | done | blocked | shelved
criteria: [KNOW-1, DRIVE-3]    # EXISTING hi ids; "done" means these hold
deliverable: "a test that fails without the change and passes with it"
report: "hc send t7 '<summary>'"      # where the assignee reports back
chough_session: q-294         # == id, when this checkout is a chough project
```

`state` mirrors the chough session lifecycle (`new/use/list/close/shelve`), so
`open→running→{done,blocked,shelved}` maps 1:1 onto `chough session` verbs and the
record never drifts from chough. `criteria` are existing HI ids, so "done" is
decided by the existing `chough cases check` / `chough change ready`, not by the
quest record.

**How a quest routes to a subagent** (the actual command the system would emit):

```
tob quest open q-294 --parent q-290 --assignee flint-worker --kind subquest
  # 1. writes .tob/quests/q-294.md
  # 2. in a chough checkout: chough session new q-294  (+ declare paths / criteria)
  # 3. hc run --bg --name w-294 --parent <q-290's hc> \
  #          --label quest=q-294 --label kind=subquest \
  #          --cwd ~/Development/_worktrees/294 \
  #          flint-worker "<exact task from the quest record>"
  # 4. join: hc wait q-290 --children   (never a sleep loop — template :30)
  # 5. when done: chough change ready q-294 && chough cases check  → flip state=done
```

`--parent` ties the child terminal to its parent; `--label quest=<id>` tags it so
`hc events` / `hc label` can be queried; `hc wait --children` is the barrier;
`chough change ready` / `cases check` is the done-gate. None of this is new —
`nemotron-orchestrator.md:29` already describes steps 3-4 by hand. The quest system
is that same sequence with a named node and a durable record.

**How it hooks into chough + hi (the two real integrations, kept minimal):**
- **chough:** in a chough checkout, `quest.id == chough session id` and
  `chough inbox` is the parent↔subagent channel. A quest's `state` follows
  `chough session` verbs. No new chough concepts.
- **hi:** a quest's `criteria` are existing HI ids (a new optional family `QUEST`,
  or just reused `DRIVE/KNOW` ids — `hi retire`/`index` already handle a family
  file). `chough cases check` already refuses a quest with an empty/ invented
  criteria list, so the quest record inherits HI's "an id that never moves" safety.
- **reporting *into* the knowledge layer (item 2):** a finished quest appends one
  dated entry to a `.tob/context` domain (e.g. `tob context remember "q-294 done"
  --domain questlog`), and its brief can be filed as a `research/*.md`. It does not
  write the vault.

**Proposed (not yet built) command surface**, minimal:
`quest open|list|tree|wait|done|block|shelve`. `tree` prints the `--parent` graph
from `.tob/quests/*.md`; `wait` wraps `hc wait --children`; `done`/`block`/`shelve`
flip `state` and call the matching `chough session` verb. Everything else is
`hc`/`chough`/`hi` unchanged.

---

## 2. Knowledge

The knowledge layer has **two distinct stores**, and the report must not conflate
them.

**(a) The Obsidian vault at `~/Private/notes` — personal, READ-ONLY.**
`Sources/TobKit/Obsidian.swift` (client `ObsidianClient`, init `vault: URL`):
- `listNotes()` (`:20-39`): recursive `.md` enumeration, hidden/package files
  skipped, sorted by path.
- `read(relativePath:)` (`:45-50`): returns contents or nil.
- `search(containing:)` (`:60-95`): case-insensitive substring over contents with a
  ±60-char snippet (see item 3).
- `appendEntry(relativePath:title:body:)` (`:100-118`): appends a timestamped
  `### title` entry, creating the file/parent dir if absent.

Wired via `tob notes <list|read|append>` (`main.swift:140-186`) and surfaced in
`context show` (`main.swift:412-540`, "vault (…)" section lists the 5 most recent
notes). **This is the user's private vault.** The house rules say `~/Private/notes` is
read-only for tooling. Note that `appendEntry` *can* write to it, so **the proposal
is to NOT add any quest/write path that targets `~/Private/notes`** — quest reporting
goes to `.tob/context/` (gitignored, per-machine), never to the vault.

**(b) "Memory domains" — TOB's own durable, cross-project memory.**
This is the real per-domain memory. `Sources/tob/main.swift:372-663`
(`Context` + `Show/Remember/Recall/ListDomains/Search`):
- Storage: `.tob/context/<domain>.md`, one dated `### yyyy-MM-dd HH:mm:ss` entry per
  `remember` (e.g. `.tob/context/general.md`, `.tob/context/todo.md` exist today).
  Default domain `general`; a legacy flat `.tob/context.md` is still read
  (`Context.legacyContextFile`, `:386-388`; backward-compat print at `~530`).
- `remember <text> [--domain D]` (`:542-577`) appends; `recall [--domain D]`
  (`:579-601`) prints; `list-domains` (`:603-626`) lists domain files; `show`
  (`:412-540`) is the cross-project briefing (chough + specsync + vault recents +
  all domains).
- This `.tob/` tree is **gitignored** (`gitignore:6`, confirmed via
  `git check-ignore .tob/` → `.gitignore:6`), i.e. per-machine runtime state, not
  committed. It is the natural home for a `questlog` domain and for
  `.tob/quests/`.

---

## 3. Indexing

**There is no full-text index; "search" is a live scan.**
`tob context search <query>` (`main.swift:628-663`) calls
`ObsidianClient.search(containing:)` (`Obsidian.swift:60-95`), which:
- **indexes nothing.** It re-enumerates the vault on every call
  (`FileManager.enumerator`, `.skipsHiddenFiles, .skipsPackageDescendants`), reads
  each `.md`, lowercases it, and does a `range(of:)` substring match
  (`:66-90`).
- **index format:** none — pure `String.lowercased().range(of:)`, one match per
  file, snippet = ±60 chars around the first hit (`:76-83`), results sorted by path.
- **scope:** only `~/Private/notes`, only `.md`, only the first hit per file,
  substring (no word/token, no ranking, no context-window beyond ±60 chars), and it
  **cannot match across files** or by heading.
- **query path:** `tob context search` → `ObsidianClient.search` → per-file scan.
  No build step, no cache, no index file on disk.

**Gaps (the design's indexing backlog):**
- **Nothing is indexed for specs / quests / projects / the `.tob` memory itself.**
  The scan is vault-only. There is no `tob search` over `research/`, `hi/`,
  `.specsync/`, `.tob/quests/`, or the chough/SpecSync records. A quest system
  would need a way to find "which quest has KNOW-1" — today that is a hand `rg`.
- **No incremental / cached index.** Every call re-reads the whole vault; fine at
  this scale, but a real index (e.g. a `ripgrep`/SQLite sidecar, or a `.tob/index/`
  JSON snapshot) would let quests and memory be searchable, not just the vault.
- **Substring-only, first-hit-only, single-store** limits ranking and cross-file
  search.

Recommendation (item 3 of "not yet"): leave the vault scan as-is; if indexing grows,
add a **separate, opt-in** full-text index that also covers `.tob/quests/` and
`hi/`, never write into the vault to build it.

---

## 4. Folders / workspace

**How the CLI knows about "projects" (the workspace it reaches into).**
`Projects` (`main.swift:240-304`) is a **hard-coded allow-list**, not a discovery
scanner. It defines a fixed `known: [URL]` list (`:248-258`) and, for each that
exists, reports kind (`swift-package`/`rust`/`obsidian-vault`/`other`, `:265-270`)
and tags (`SPM` if `Package.swift`, `chough` if `.chough/`, `specsync` if
`.specsync/`, `:259-264`). `Status` (`:306-370`) has its own **separate, shorter**
hard-coded list (`:312-317`: chough, AppState, augur, _tob) and runs
`chough status` / `specsync check` per project. Both lists are duplicated literals —
a real inconsistency (a new project must be added in two places, and neither
reflects the other). `doctor` (`:89-137`) takes `--root` (default
`kit.choughProject`) instead.

**The folder model a user can rely on today:**
- **Workspace root:** `~/Development` (`Projects` default `--root`, `:250`; also the
  known-list base). Sub-projects under `~/Development/CorvidLabs/` and
  `~/Development/{AppState,augur,_tob}`.
- **This toolkit:** `~/Development/_tob` (`TobKit.tobWorkspace`,
  `Sources/TobKit/TobKit.swift:43-46`), with
  - `.tob/context/<domain>.md` — durable memory (item 2b), gitignored.
  - `herdr-templates/<name>.md` — the 5 agent templates (item 1, ingredient 1):
    `flint-worker, flint-reviewer, nemotron-orchestrator, nemotron-reviewer,
    qwen38-reviewer`. Copy to `~/.config/herdr-core/templates/` to register
    (noted in `.tob/context/general.md`).
  - `models/` — ML weights (`models/voice/*.pt|*.onnx|*.pth`), gitignored
    (`gitignore:11-15`).
  - `tools/*.py` — image/voice/bench backends.
  - `research/*.md` — the briefs (item 1a). **Tracked.**
  - `docs/` — `MODELS.md` + `images/` sample gallery. **Tracked.**
- **Vault:** `~/Private/notes` (`TobKit.lifeNotesVault`, `:55-58`) — read-only, item 2a.
- **Chough project:** `~/Development/CorvidLabs/chough` (`:49-52`), the default
  `--root` for `doctor`/`context`'s chough section.
- **Installed binaries:** `~/.local/bin/{tob,chough,hc,hi,vault,moshi}`;
  `specsync` at `/opt/homebrew/bin/specsync` (`TobKit` `:62-79`).
- **Orchestra:** Ollama `localhost:11434`, 4 GPU slots; seats printed by
  `tob env` / `tob guide models` (`TobKit.orchestraSummary`, `:23-37`) and
  `docs/MODELS.md`.

**Folder gaps:** `Projects`/`Status`/`doctor` use **three different hard-coded
project lists**; a "quest" workspace (one checkout per quest, per house rule) has no
place in any of them. Recommend (item 4 of "not yet"): one shared source for the
project list, and — if quests get real — a `tob quest tree`/`status` that reads
`.tob/quests/` rather than the vault or the hard-coded lists.

---

## 5. Naming

**The inconsistency (four names, one thing):**

| Thing | Name now | Where |
|---|---|---|
| Folder | `_tob` | `~/Development/_tob`; `TobKit.tobWorkspace` `:43-46` |
| Swift package | `LocalTools` | `Package.swift:19` |
| Product / binary | `tob` | `Package.swift:20-21`; `main.swift:8-10` |
| GitHub repo | `0xLeif/local-tools` | `git remote -v`; CI `:26` `path: tob` |
| README title | "LocalTools — the `tob` CLI" | `README.md:1` |
| CI job | "Checkout LocalTools" | `.github/workflows/ci.yml:24` (but `path: tob`) |

The release binary is a **real copy** at `~/.local/bin/tob` (Mach-O arm64, ~3.3 MB,
not a symlink — `ls -la ~/.local/bin/tob`). The `fledge.toml` `install` task
(`fledge.toml:11-18`) copies `.build/release/tob → ~/.local/bin/tob`; CI's
"Run `tob env`" (`ci.yml` "Run tob env" step) invokes that path. **That path is the
only thing that must not move.**

**Recommendation:**
1. **Keep the binary `tob` — it is the anchor.** It is the user's name for the
   toolkit, short, memorable, and already installed everywhere. Renaming it is
   high-churn for zero value and would break the release. *Do not rename the
   binary.*
2. **Rename the GitHub repo `local-tools` → `tob`.** "local-tools" is generic and
   says nothing about whose tools or what they do; the repo *is* Tob's toolkit and
   the public product name is `tob`. The repo should match the binary.
3. **Rename the Swift package `LocalTools` → `Tob`** (`Package.swift:19`) and the
   CI job "Checkout LocalTools" → "Checkout tob" (`ci.yml:24`). Low churn; no effect
   on the installed binary.
4. **Update the README title** to `# tob — the local agent/CLI toolkit`.
5. **Folder `_tob` → `tob`: do last, or not yet.** The leading underscore reads as
   "scratch / not a shipped package," which may be deliberate; and it is the one
   name that is *load-bearing* (hard-coded in `TobKit.tobWorkspace`, referenced by
   `fledge.toml`, and CI already checks out `path: tob`, so CI already expects a
   folder named `tob`, not `_tob` — another inconsistency). Renaming it means
   updating `TobKit.swift:43-46`, `fledge.toml`, and CI together, in one commit.

**Rename plan that does NOT break the release at `~/.local/bin/tob`:**
- **Step 1 — binary untouched (the invariant).** The product name stays `tob`, so
  `.build/release/tob → ~/.local/bin/tob` keeps working exactly as today. Nothing in
  steps 2-4 touches the install target.
- **Step 2 — repo rename via GitHub** (`local-tools` → `tob`). GitHub keeps the old
  name redirecting (web 301s, git remote auto-updates on next fetch). Then
  `git remote set-url origin git@github.com:0xLeif/tob.git` locally. No local file
  changes; the release is untouched.
- **Step 3 — package + CI + README** in one commit: `Package.swift:19`
  `name: "Tob"`, `ci.yml:24` job name, `README.md:1` title. Rebuild + reinstall via
  the existing `fledge.toml` `install` lane; the binary path is unchanged.
- **Step 4 (optional, last) — folder rename** `_tob → tob`, with coordinated edits to
  `TobKit.swift:43-46`, `fledge.toml`, and CI `path`. Verify `tob env` prints the
  new `workspace:` and that `~/.local/bin/tob` still runs.

**Also fix while touching these files:** `fledge.toml:42,46,58` forward
`tob chough / tob specsync / tob hi`, which commit `823b280` ("Remove
chough/specsync/hi/hc passthroughs") deleted from `main.swift`. Those tasks now fail;
delete them (keep `tob hc`, which still exists).

---

## What I would NOT do yet

- **Do not build a `tob quest` command, a quest store, or a new family yet.** The
  design in §1b is a proposal; before writing Swift, validate the real `hc`
  `--parent`/`--label`/`--children`/`--outlive-parent` semantics on this machine
  (one live `hc run … --parent … --label quest=… ; hc wait --children` round-trip),
  and confirm `chough cases check` accepts a quest's criteria list. Building the
  record format first, then the command, is the wrong order.
- **Do not write to `~/Private/notes` from any quest/knowledge path.** It is the
  user's private vault and read-only for tooling (house rule + item 2a). Quest
  reporting goes to `.tob/context/` (gitignored), never the vault.
- **Do not make a quest a second ledger.** It must point at the chough session and
  the HI ids and never restate their state (KIND-1, item 1b). No quest store that
  re-implements chough/hi/specsync state.
- **Do not index the vault to power a quest index, and do not write an index into
  the vault.** If indexing grows (item 3), it is a separate opt-in store over
  `.tob/quests/` + `hi/`, with the vault scan left as-is.
- **Do not rename the binary `tob`.** It is the release anchor.
- **Do not commit or push anything** (including this report) without the human's
  explicit yes (house rule). This file is a new, untracked deliverable.
- **Do not "fix" the hard-coded project lists** (`Projects`/`Status`/`doctor`) in the
  same change as the quest design — that's a separate, mechanical dedup.

---

## 3 concrete next actions for the human to approve

1. **Validate the quest runtime on real `hc` before any Swift.** Run one live
   parent→child round-trip (`hc run --bg --name w-q --parent <t> --label quest=q --label kind=subquest … ; hc wait --children`) and confirm `--parent` nesting + `hc events`/`label` give the tree the design assumes. *Approve = I get to run these read-only `hc` probes.*
2. **Approve the naming plan (§5), starting with the two zero-risk renames:** repo `local-tools` → `tob` (GitHub, redirects old name) and package `LocalTools` → `Tob` + README/CI title, **keeping the binary `tob` and the `~/.local/bin/tob` release untouched.** *Approve = I can open the repo rename + a `Package.swift`/`ci.yml`/`README.md` commit for your review (no push until you say).*
3. **Approve fixing `fledge.toml` staleness** (delete the `tob chough / specsync / hi` tasks at lines 42/46/58 that commit `823b280` removed) — a one-file, no-behavior-risk cleanup. *Approve = I can edit `fledge.toml` and show the diff for your review.*

---

### Appendix — files read / referenced
- `Sources/tob/main.swift` (all subcommands; `context` 372-663, `projects` 240-304,
  `status` 306-370, `hc` 1066-1090, `doctor` 89-137, notes 140-186).
- `Sources/TobKit/{TobKit,Hc,Chough,HumanIntent,Obsidian,Shell,SpecSync,Logging}.swift`.
- `Package.swift`, `fledge.toml`, `.github/workflows/ci.yml`, `README.md`,
  `docs/MODELS.md`, `herdr-templates/*.md`, `research/{android-sidequest,
  voice-models,image-gen}.md`, `.tob/context/{general,todo}.md`.
- Live `--help` from `~/.local/bin/{hc,chough}` and `/opt/homebrew/bin/hi`
  (read-only; used to ground §1's "ingredients exist").
- `~/Development/CorvidLabs/chough/hi/{knowledge,drive}.md` (HI family/criterion
  format for the §1b criteria design).
