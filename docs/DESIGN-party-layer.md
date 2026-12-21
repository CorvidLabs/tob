---
title: "Party layer design — roles, parties, casting and review independence for tob 1.0"
date: 2026-11-25
author_model: omlx/Qwen3.8-27B-oQ6e-mtp (design author, pi via hc t17y; quest q-15)
kind: design
tags: [party-layer, roles, parties, casting, quests, guild, review-independence, quest-q-15, tob-1-0]
sources: ["quest q-15 (Leif's 2026-11-25 dispatch: five layers, ownership, resolution, missions, casting, review levels, degenerate cases; same-day addition: the tob agent surface and party-as-council; same-day revision round: the resolution-order fix — project most specific, git-config precedent — and the quest board as a first-class artifact: claims, side-quest scopes, rewards; council review round 2 (Astra + Fable, 2026-11-25): the independence-level direction and the rewritten §4.1 worked example (A1/F1), the council protocol — members first, lead last, launch-handle consumption, the conductor's deadline (A2), seat-bound casting with pre-spawn revalidation (A3), the full rule overlay and the seat placement merge (A4), the .tob ignore narrowed to .tob/context* (F2), the guild pinned to the quest's recorded commit (F3), and solo-machine independence — distinct weights, queue-not-downgrade, the named degraded path (F4); council review round 3 (Astra + Fable, 2026-11-25): the no-lead-turn path — a failed convening records, logs the members' outputs, dispatches nothing, and returns a claimed quest to the board (A2-residual), the cast-time seat binding digest compared before every spawn (A3-residual-1), the seat's distinct runtime and harness fields per provider doc §5.1 (A3-residual-2), the project party file composes characters and context but never selects a configured seat, harness or provider (A3-new-conflict), the guild pin's stated trust boundary — in-repo tampering detected, record-store tampering not — with the load-time cross-check against the shipped floor and human escalation on divergence (guild-pin-trust, Fable B1), the untagged-quest shipped-floor fallback with a recorded warning (Fable B2), the honest same-user-writable quest record (Fable N1), the repo-name-to-clone resolution rule and the clone-lacks-the-SHA block (Fable N2), the repo for non-quest commands (Fable N3), the pinned commit SHA in the session record covering guild and project party (Fable N4), the inverted level wording in §7 (Fable N5), and refusal aborts the load — no dropped keys (Fable N6))", docs/DESIGN-character-layer.md (approved 2026-11-24), docs/DESIGN-harness-layer.md (approved 2026-11-24), docs/DESIGN-provider-layer.md (approved 2026-11-24), docs/AGENTS.md, docs/MODELS.md, docs/QUEST.md, docs/COUNCIL-FINDINGS.md, docs/ARCHITECTURE.md]
agent_review: approved
human_review: approved (Leif, "Approve design (Recommended)", pi chat t14z design interview 2026-11-25; ratified with citation "Ratify all 4 (Recommended)", pi chat t14z records-repair interview 2026-11-27; relayed by pi-t14z)
---

# Design: tob's party layer — roles, model profiles, parties, casting and review independence

- **Quest:** q-15 — the party/team/role layer for tob 1.0.
- **Extends:** design batch 1 (approved 2026-11-24): the character layer (q-10), the provider
  layer (q-11) that introduced the Seat noun, and the harness layer (q-13) that introduced the
  Harness trait. This document references the Seat design and the character layer; it changes
  neither.
- **Change kind:** **design only.** No product code. `Sources/`, `Package.swift` and `specs/`
  are not touched by this change; implementation is a later slice.

## 1. Purpose and scope

Design batch 1 made three nouns portable: the **provider profile** (any OpenAI-compatible
endpoint as a profile), the **harness profile** (any agent runtime as a profile), and the
**seat** that joins a model to a runtime and a provider (provider doc §5.1, harness doc §5).
It also made agents into **characters** with evidence-fed stats. What the council's adopted
sequencing deliberately deferred — the DEFER list in COUNCIL-FINDINGS names "XP/levels/parties/
guilds/rook hooks" — is the layer between the human and the seats: *who works with whom, in what
shape, and how independent the review is*.

This design fixes that layer for 1.0:

- the five layer objects — rule, role, model profile, character, party recipe — and how they
  render into the template a spawned agent actually reads (§2);
- who owns and stores what, on the principle that **tob is the single surface** (§3);
- how shipped, guild, project and global values resolve together (§4);
- parties sized to the machine, quest assignment, and the quest board as a real artifact
  agents read and claim on: scope tags, side quests, rewards (§5);
- the casting algorithm behind `tob party cast` (§6);
- review independence levels, recorded on every review (§7);
- degenerate machines: one model, cloud-only, mixed (§8);
- the `tob agent` driving surface and the party-as-council protocol (§9 — Leif's 2026-11-25
  addition to this quest).

It does not design the implementation, the backend, or any new XP economy. Numbers in this
document are either cited measurements or labeled examples; nothing is invented.

## 2. The five layers

Council-agreed (2026-11-24/25): five objects, one rendering rule.

| Layer | What it is | Lives in | Changes by |
|---|---|---|---|
| **Rule** | House rules. ONE authority; included by reference. | shipped in the tob binary | a tob release, human-approved |
| **Role** | A model-independent job spec: duties, deliverable, hard requirements, soft preferences. | shipped in the tob binary | a tob release |
| **Model profile** | Per-machine capability: family, context, rate, concurrency, memory, measured strengths, quirks. | tob's user store | discovered + measured by tob |
| **Character** | The RPG layer: name, personality/voice, XP, level, skills. Extends the approved character layer. | tob's user store | computed by tob; the voice is set once |
| **Party recipe** | A named formation: seats, counts, review edges, constraints. | user store (global) / repo (project) | cast by tob, editable through tob |

### 2.1 Rule — one authority

Exactly one rule bundle is authoritative per tob version. The bundle ships inside the binary, so
every machine running the same tob build has byte-identical house rules, and there is no second
copy on any disk that could drift.

- **Included by reference.** A rendered template does not carry the rule text as a second copy.
  It names the bundle by id and version (`rules: house@<version>`); the running binary resolves
  the text. `tob rules show` prints the current bundle for a human — a view, not an authority.
- **Tighten only.** The only permitted change is *addition*, and only by a more specific layer
  (guild, project, global) as an overlay that tightens (§4.1). No layer replaces, removes or
  softens a shipped rule.
- **Update path.** The bundle is drafted in the repo, versioned, and shipped in the binary; a
  human approves each bundle at release. The mechanism is open question OQ-9.

### 2.2 Role — the model-independent job spec

A role names no model and no character; that is what makes it model-independent, and it is why
casting may fill one role with any model that passes. A role has a stable `name` plus four spec fields:

| Field | Meaning |
|---|---|
| `name` | Stable id a party recipe references (`worker`, `primary-reviewer`, …). |
| `duties` | What the role does, in plain sentences. |
| `deliverable` | What a finished job is. |
| `hard` | Requirements casting may filter on: `min_context_window` (tokens), `access` (read-only or write), `tools` (tool permissions). |
| `soft` | Preferences scoring may rank on; nothing in `soft` is mandatory. |

Hard requirements are the only role input casting may filter on (§6 step 2); soft preferences
are the only role input scoring may rank on (§6 step 3).

Illustrative specs (values illustrative; the context numbers are the seated models' measured
262,144-token windows, provider doc §2.1):

```toml
# Shipped in the tob binary — illustrative, not final text.

[role.worker]
duties      = "One scoped task in its own checkout: read, implement, test, commit on its own branch."
deliverable = "A committed diff with a test that fails without it and passes with it, plus an honest report."
hard = { min_context_window = 262144, access = "write", tools = ["bash", "read", "edit", "write"] }
soft = "Strong at the repo's primary language; fast on one bounded task."

[role.primary-reviewer]
duties      = "Read-only review of one diff: name every finding, give a verdict."
deliverable = "A pass/block verdict with every finding named. An empty final message is a failed review."
hard = { min_context_window = 262144, access = "read-only", tools = ["read", "bash(read-only)"] }
soft = "Has found real bugs in prior reviews; never the author of the diff under review."
```

The seats that exist today map onto the shipped role set (docs/AGENTS.md's six seats:
orchestrator, primary reviewer, second reviewer, checker, worker, deep reviewer; the writer
role is the design's proposed seventh).

### 2.3 Model profile — per-machine capability

One record per model id *on this machine*: family (a model fact, from the shipped catalog),
context window, rate (tok/s), concurrency (how much parallel work it tolerates), memory
footprint (RAM/VRAM), measured strengths (scorecard means — the same evidence the character
layer reads), and quirks (e.g. GLM serves best one request at a time — docs/AGENTS.md, measured
on this Mac).

- **Discovery** is the provider layer's job: the generic OpenAI-compatible `/models` probe
  (provider doc §6) plus the oMLX status surface, seeded by the shipped known-model catalog
  (model ids, families, vendors, base quirks).
- **Measurement** comes from the repository's existing instruments: the benchmark scripts under
  `tools/` (bench_models.py et al.), the scorecard stores (docs/evidence/), session records, and
  provider usage for throughput — the council's F12 note (throughput from provider usage, not
  herdr status lines) applies here too.
- **Storage** is the per-machine store, `~/.local/share/tob/models/` (proposed path), one
  profile per model id with a provenance list per field. The character layer's one rule —
  "every stat is computed from evidence. Nothing is hand-set" — applies to model profiles:
  an unmeasured field renders `unknown`, never a guessed number.
- **Per-machine, never portable.** The same model id on two Macs is two profiles. A profile
  never travels in a repo or a party file.

### 2.4 Character — voice only, never a rule

The character layer (q-10, approved) is unchanged: name, personality/voice, XP, level, skills,
evidence-fed stats, the ledger, the panel. The party layer adds exactly one constraint, stated
once here:

**A character changes VOICE only. It can never add, drop or soften a rule.**

The voice is the last layer rendered into the template (§2.5) and the renderer marks it
non-normative: a voice line that tells the agent to skip a duty or a rule is a render-time
refusal, loud, with a plain message (TOB-6). Why the constraint exists for parties: one
character is cast across many parties over time. If voice could carry rules, the same identity
would hold different obligations in different parties, and "one authority" (§2.1) would be
false again.

XP and level remain display-only (character layer §4); they never become casting inputs either
(§6 step 3).

### 2.5 Party recipe — constraints on edges, not models

A party recipe is a **named formation**: seats (seat id → role id, with a count), review edges
(directed: reviewer seat → reviewed seat, carrying a minimum independence level, §7), and
constraints.

**Constraints sit on edges, not on models.** An edge constraint — "this review must be level 1:
different family" — binds the *pair* of seats, not a model. That is what allows one model to
hold several seats: the current orchestra seats GLM in both the orchestrator seat and the
second-reviewer seat (docs/AGENTS.md). That is legal because the constraint is on the
second-reviewer → worker edge (it demands a different family from the worker's model), and the
edge is satisfied when the worker is Flint (Recursive). No constraint says "GLM may not appear
twice"; each edge says what its pair must satisfy.

A recipe names **roles, never models or characters** — casting does the filling (§6). Formation
shapes ship in the binary as known shapes (a shape = seats + edges over role ids, no models).
Leif's vision examples for 1.0 (2026-11-25 dispatch) are parties of 5, 3 and 4; illustrative:

```toml
# Shipped formation shape — illustrative, not final.
[shape.three]
seats = { lead = "orchestrator", reviewer = "primary-reviewer", worker = "worker" }
edges = { review = { from = "reviewer", to = "worker", min_independence = 1 } }
```

**The rendered template.** One synthesis rule:

```text
rendered template = role + rules + model quirks + rule overlay (guild + global + project) + character voice
```

| Part | From | Authority in the template |
|---|---|---|
| duties, deliverable, hard requirements | the role (shipped) | normative |
| rule reference (`rules: house@<version>`) | the rule bundle (shipped) | normative; one authority |
| quirks | the model profile (measured, per-machine) | informational ("serves best one request at a time") |
| rule overlay | the accumulated rule additions of the §4.1 chain — guild + global + project, tighten-only | normative additions |
| voice | the character (user store) | non-normative — voice only (§2.4) |

**Placement is merged by seat across the same chain** (§4.2): an explicit character placement wins for the seat it names — the project party's placement over the character's global default — and every seat the project party leaves unset **inherits the global placement**. An explicit placement that cannot be filled (a character with no available seat, or a seat whose model fails a hard requirement) is **reported infeasible first** — the seat, the character, and why — and only then does casting substitute another character; the substitution is a loud refusal of the explicit placement (TOB-6), never a silent re-roll.

**Templates are generated output, never hand-edited.** The hand-maintained Herdr templates that
exist today (`~/.config/herdr-core/templates`, mirrored in the repo's `herdr-templates/`) are
the migration input: the first tob release seeds the shipped roles and rule bundle from them,
and after that a tob-spawned agent always receives a rendered template. The directory remains
readable for humans and for migration; keeping it as a generated artifact or retiring it is
open question OQ-8.

**Render happens at spawn**, wired ship-style (record the resolution, then take the native
step, the way a chough change ships):

1. read the cast party file;
2. resolve each party seat: its configured seat — model + provider + harness revalidated
   against the current user config, including the cast-time binding-digest compare (§6 step
   7) — the role, the model profile, the character, and the accumulated rule overlay (guild
   + global + project, §4.1);
3. render the template into the session directory (`~/.local/share/tob/sessions/<id>/` — the
   session-scoped location the provider doc's fresh-Mac mapping already uses);
4. record the resolution in the session record (party seat → configured seat reference, role
   id, model id, template hash, provider profile, harness profile, the seat's cast-time
   binding digest, and the guild file's hash at the quest's pinned commit SHA — the one ref
   under which the guild and the project party file were read (a non-quest spawn has no pin:
   the working-tree file's hash instead, §4.3); §3: the policy the session ran under is fixed
   and auditable);
5. call the Harness trait's `spawn` with the seat and the rendered template as the task-side
   content.

The session record is what a later invocation reconnects to (harness doc §2.2: durable turn
handles, detached supervisor). The **seat itself is unchanged** — still the noun both
batch-1 layers consume, with its four distinct fields: `runtime` (the agent runtime binary),
`model`, `provider`, and `harness` (the backend profile — provider doc §5.1, harness doc §5).
The rendered template is the task-side content a spawn carries, not a seat field; and the
harness profile selects the backend, it does not supply the runtime. This layer adds only
the *content* the template carries.

```mermaid
flowchart TB
    subgraph shipped["Shipped in the tob binary (portable) — as of 2026-12-05"]
        SHAPE["Formation shapes: solo/three/five/advisors + canonical roles (Party.swift)"]
        CHARACTER["Character: name, voice, XP, level, skills — voice only, never a rule (shipped, character panel)"]
    end
    subgraph designed["Designed, not shipped"]
        RULE["Rule: house rules — one authority, included by reference"]
        ROLE["Role: model-independent job spec (duties, deliverable, hard reqs, soft prefs)"]
        CATALOG["Known-model catalog: ids, families, base quirks"]
        PROFILE["Model profile: context, rate, concurrency, memory, measured strengths, quirks"]
        BUDGET["Concurrency budget: a measured machine fact"]
    end
    subgraph repo["Repo (committed)"]
        GUILD[".tob/guild.toml: min review independence per risk class, extra rules, required formation — no model or character names; tightens, never loosens"]
        PARTY[".tob/party.toml: project party — composes characters + context; never a seat, harness or provider (§6 step 7)"]
    end
    RECIPE["Party recipe: seats, counts, review edges, constraints — constraints on edges, not models"]
    CAST["tob party cast — shipped: bind each shape role to the first configured seat declaring the role, refuse loudly otherwise; binding digests re-validated before spawn. Designed (not shipped): inventory, measured-profile scoring, memory fit, budget, most-constrained-first with backtracking"]
    RADD["Rule overlay: accumulated rule additions — guild + global + project, tighten-only"]
    TPL["Rendered template (at spawn): role + rules + quirks + rule overlay + voice — generated, never hand-edited"]
    SEAT["Seat (provider doc §5.1): runtime + model + provider + harness — four distinct fields; the template is task-side content"]
    TRAIT["Harness trait spawn: herdr first, rune-shell second"]

    SHAPE --> RECIPE
    ROLE --> RECIPE
    RECIPE --> CAST
    CATALOG --> CAST
    PROFILE --> CAST
    CHARACTER --> CAST
    BUDGET --> CAST
    GUILD --> CAST
    PARTY --> CAST
    CAST --> TPL
    ROLE --> TPL
    RULE --> TPL
    PROFILE --> TPL
    RADD --> TPL
    CHARACTER --> TPL
    TPL --> SEAT
    SEAT --> TRAIT
```

## 3. Ownership and storage — tob is the single surface

Leif's rule for 1.0: the human and the agents talk to one CLI. **tob creates, reads and writes
every registry; users never hand-edit the machine stores.**

| Artifact | Where | Why |
|---|---|---|
| Rule bundle (versioned house rules) | shipped in the tob binary | one authority, portable (§2.1) |
| Roles | shipped in the tob binary | model-independent, portable (§2.2) |
| Formation shapes | shipped in the tob binary | portable defaults (§2.5) |
| Known-model catalog | shipped in the tob binary | seeds discovery (§2.3) |
| Model inventory + measured profiles | `~/.local/share/tob/models/` (proposed) | per-machine measurement |
| Machine facts: RAM, GPU, concurrency budget | `~/.local/share/tob/machine.toml` (proposed) | measured machine facts |
| Characters: mapping `~/.config/tob/characters.toml`; computed state `~/.local/share/tob/characters/` | approved in the character layer (§2, §3 there) | unchanged |
| XP ledger `~/.local/share/tob/ledger/events.jsonl` | approved in the character layer (§6 there) | unchanged |
| Global parties (pinned casts) | `~/.local/share/tob/parties/` (proposed) | per-machine formations |
| Project guild policy `.tob/guild.toml` | committed in the repo | repo policy; no model/character names |
| Project party files `.tob/party.toml` (etc.) | committed in the repo | composition of global characters + project context — never a configured seat, harness or provider (§6 step 7) |
| Quest records | `TOB_QUESTS` (default `~/.tob/quests`), docs/QUEST.md | predates this layer; holds the guild pin — a same-user, agent-writable store (§3's trust boundary) |
| Seats + harness profiles `~/.config/tob/tob.toml` | approved in the harness/provider docs | unchanged |
| Provider profiles `~/.config/tob/providers.toml` | approved in the provider doc | unchanged |

**Guild policy.** `.tob/guild.toml` is committed in the repo and carries: the minimum review
independence per risk class, extra rules (tightenings only), and the required formation for the
repo's work. **No model or character names in it** — a guild file must stay correct on any
machine that casts it, so it may name only roles, risk classes, independence levels and counts.
The guild may **tighten** shipped rules, **never loosen** them: a loosening is refused at load
with a plain message (TOB-6) and is never applied. Guild policy applies to any quest run in
this repo, from any machine — and it is read where the worker cannot touch it. The working
tree belongs to the worker running the quest, and a worker that deletes `.tob/guild.toml`
would pass the load check silently (no guild means the floor applies — a loosening by
omission). The guild is therefore read from the quest's repo (its `repo:` scope tag, §5.5)
**at a pinned commit** — pinned once, at quest creation, and never re-pinned by a claim:

- **The source ref.** The pin is the SHA of the repo's HEAD at the moment of quest creation —
  the commit tob resolves from the repo the quest's `repo:` tag names (§5.5), through the
  `tob projects` list (a 1.0 extension: today it is a fixed-path list keyed by
  last path component; the registry semantics land with 1.0). The quest record stores
  the pinned SHA and the hash of `.tob/guild.toml` at that SHA — a 1.0 extension of the quest
  record like the claim field (§5.4). When the tag's name does not resolve to a local clone
  at creation, the quest pins no guild: the record carries a recorded warning (`no guild pin
  — repo <name> not resolvable at creation`) and the quest runs at the **shipped floor only**.
  If the pinned SHA itself has no `.tob/guild.toml`, the record says so (`guild: absent at
  <sha>`) — the absence is a recorded fact at creation, not a discovery by omission later.
- **The recorder.** tob records the pin, at creation, from the resolved repo's own git state —
  not from any claimant's checkout, not from an argument. A claim (§5.4) — an agent that
  claims for itself, a single character claiming a side quest alone (§5.5), or a party —
  records the claimant and **never touches the pin**: a worker cannot choose its policy
  commit from the commit it happens to be standing in.
- **The trust boundary, stated honestly.** The pinned SHA is immutable in git, but the quest
  record that holds it is a same-user store — the character layer's note stands: agents on a
  machine share one user and the stores are agent-writable (character layer §4, the
  counterparty rule). The pin therefore detects **in-repo tampering** — a worker that edits
  the working tree, or commits a loosened guild to its own branch: the load reads the pinned
  SHA, neither the tree nor the branch — and it does **not** detect record-store tampering:
  an agent that rewrites the quest record can re-pin the guild to a looser or absent commit.
  The backstop is the load-time cross-check (§4.3): the guild at the pinned SHA must match
  the hash the record holds, and it must tighten the **shipped floor as carried by the binary
  that is loading it** — a floor that ships in the binary, which no agent can edit. On
  divergence — a hash mismatch, a loaded guild below the current floor (including floor drift
  after a tob release, or a re-pin to a looser commit), or a resolved clone that lacks the
  pinned SHA (a single-branch clone may not contain it) — tob applies nothing and does not
  re-pin on its own: the quest is `blocked` with a plain message (TOB-6) naming the
  divergence, and a **human reviews** — a human gate — which ref is authoritative, then
  re-pins through tob (a human action, recorded with the actor). A silent floor-only fallback
  is never taken here: it would be the loosening-by-omission the pin exists to close.
- **An untagged quest** (no `repo:` tag) has no guild and no repo to pin: it resolves to the
  **shipped floor only**, with a recorded warning at creation (`no repo: tag — guild pin:
  none; policy: shipped floor only`) that the board and every load surface. (The
  project-party composition keys, §4.2, still apply; only the guild layer is absent.)

The guild file's **hash is recorded in the session record** too (§2.5, step 4), together with
the pinned SHA: the policy a session runs under is fixed and auditable for its life.
(Alternative rejected: reading the working tree and labeling it a convention, as batch 1 did
for key isolation — here the reader is an agent with write access to the tree, so the
convention is gameable by omission; the pinned ref is cheap and is not.)

**The ignore must narrow with this feature.** Today `.tob/` is gitignored in the tob repo
(`.gitignore:6`) — the line exists for TOB's per-machine state, `.tob/context/` (docs/AGENTS.md:
gitignored, per-machine runtime state). Left as is, `.tob/guild.toml` and `.tob/party.toml`
"committed in the repo" would be silently uncommittable. This feature therefore ships with
the ignore narrowed to `.tob/context*`: only TOB's per-machine context state stays ignored,
and the guild and party files become committable.

**UX — one command per job (TOB-8):**

| Command | Job |
|---|---|
| `tob agents` | Roster: cast characters, their seats, party and live state, one line each — the character panel's render (character layer §5) |
| `tob agents show <name>` | The full character sheet: skills, stats, provenance, ledger log (the character layer's `--panel` render) |
| `tob party list` | Global and project parties: shape, seats, fill, state |
| `tob party cast` | Cast a party (§6); writes the pinned party file |
| `tob model list` | The machine's model inventory + measured profiles; `unknown` where unmeasured |
| `tob quest board` | Open quests: id, goal, kind (quest/side), size, state, blocked reason — the marketplace surface (§5) |
| `tob agent …` | Drive one seated agent or one party (§9) |

Naming touch-point: the approved character layer names `tob agent status` (panel) and `tob
agent update` (writer). The 1.0 surface moves the panel under `tob agents` / `tob agents show`
and uses `tob agent <name> …` to drive one seated agent. One renderer, two names; the
consolidation is open question OQ-3. Nothing in the character layer changes.

## 4. Resolution — global + project overrides working together

Two kinds of keys, two mechanisms. That separation is what lets "most specific wins per key"
and "project overrides global for what it defines" both hold.

### 4.1 Rule keys (constraints)

The constraint keys: minimum review independence per risk class, extra rules, egress rules,
required formations, budget adjustments. Four layers, least to most specific — the
git-config precedent (system → global → local): the narrower the context, the more specific
the layer. **The project is most specific and wins over the user's global** (Leif's stated
intent, 2026-11-25; was OQ-1, now resolved):

```text
shipped floor  <-  guild (.tob/guild.toml)  <-  global (user store)  <-  project (.tob/party.toml)
```

- **Most specific wins per key:** the effective value of a key is the value set by the most
  specific layer that sets it — the project wins over the global, the global wins over the
  guild, and the guild wins over the shipped floor.
- **The guild stays closest to the floor.** Guild policy is repo policy: it travels with the
  repo, tightens for everyone working in it, and sits directly above the shipped floor. A
  user's global and a project file may never loosen a guild rule either.
- **Rules only tighten downward:** a layer may set a key only to a value at least as tight as
  every layer below it. For ordinary keys a minimum may only rise, an allowance may only
  shrink, egress may only narrow. **Independence keys are the direction-inverted family:
  tighter means a numerically lower level** — level 1 (a different family) is the strictest,
  level 4 (no reviewer) the weakest (§7) — so each layer may keep or **decrease** the largest
  permitted level, never increase it. A project can never loosen the guild or the user's
  global; it can only add specificity. A loosening edit is refused at load (TOB-6); it is
  never applied. **A refusal aborts — it does not drop a key.** The load, and with it the
  command, stops with a plain message naming the key, the offending layer, and the layer it
  would have loosened. No key is silently dropped: dropping it would let the looser value
  below apply — a loosening by omission, the very thing the refusal exists to stop.

Worked example (independence levels — tighter is numerically lower, §7): the shipped floor
says `min_independence(risk: code) = 2` — a review at level 2 or better: a different model of
the same family, or a different family. The guild adds a risk class `security-critical` at
level 1 with a frontier model (§7) and leaves `code` at 2. The user's global file says
`min_independence(risk: code) = 1` on this machine → applies (it tightens the floor: only a
different-family review will do). The project file says `min_independence(risk: code) = 3` →
**refused at load** (it would loosen the floor and the user's global — it would accept a
same-model, fresh-context review), with a message naming both layers, and the load aborts
(the rule above). The same project file says `= 4` → refused as well (weaker still: no
reviewer at all). The same project file says `= 2` on this machine → refused as well: level 2
(same family, distinct weights) would loosen the user's global `= 1`. On a machine whose
global sets nothing for `code` — leaving the floor's 2 — that same project value `= 2`
**applies**: most specific, at least as tight as every layer below it. The identical key and
value is legal on one machine and refused on another, because the check runs against what
the layers below hold; the refusal names the layers, and a refusal aborts rather than
dropping the key. A project saying `= 1` (on either machine) applies — most specific, and it
tightens.

### 4.2 Composition keys (parties)

**Global teams and parties work in any directory:** a party in the user store is visible from
every project. A **project party** (`.tob/party.toml`) composes global characters differently
and adds project context. It references characters **by name and never clones them** — the
character's voice, XP, ledger and skills stay in the global store; one identity per character.

**Project overrides global for what it defines; global fills the rest.** If the project party
seats a character in a seat, that placement wins for this project over the character's global
default placement; for everything the project party does not define — the voice, the skill
evidence, the XP history — the global character record fills in the rest.

```toml
# .tob/party.toml — project party, illustrative.
[party.corvid-three]
shape = "three"    # a shipped formation shape
# global characters by name (never cloned):
seats = { lead = "corvid-lead", reviewer = "qwen-reviewer", worker = "bonsai-worker" }
context = "Chough-managed repo: run chough next before the first edit; never edit specs."
```

### 4.3 What a load does

Any `tob party` / `tob agent` / `tob quest` command resolves in order:
shipped values (the binary) → the repo's `.tob/guild.toml` (if present) → the global user
store → the repo's `.tob/party.toml` (if present). **For quest work, "the repo" is the
quest's repo** — its `repo:` scope tag (§5.5) — not the invocation's cwd: a quest tagged
`repo:X` started outside X still resolves X's guild and project party. **For non-quest
commands** — a `tob party cast` outside a quest, a `tob agent …` with no quest in flight, a
council round with no claimed quest — "the repo" is the git repo of the invocation's cwd, if
the cwd is inside one: read from the working tree, where the human stands and can see it (a
pin is a quest concept, §3 — no pin applies here). If the cwd is not in a repo, the guild and
project layers are simply absent: shipped floor + the global user store only.

For quest work, both files are read **at the quest's pinned commit** — the SHA is immutable
in git, though the quest record holding it is same-user-writable (§3) — and the load
cross-checks before applying: the guild at the pinned SHA must match the hash the record
holds, and it must tighten the shipped floor of the loading binary; the guild hash and the
pinned SHA go into the session record (§2.5, step 4). Any divergence — and every loosening
refusal — aborts the load with a plain message (TOB-6) naming what failed; for quest work the
quest is then `blocked` with that reason (docs/QUEST.md), and a floor cross-check divergence
escalates to **human review** before anything re-pins (§3). Conflicts follow §4.1 or §4.2 by
key kind. Every refusal is reported with the layer that set the value and the layer it would
have loosened — and it aborts the command rather than dropping the key (§4.1).

## 5. Party missions and the quest board

### 5.1 Parties sized to the machine

A machine holds multiple named parties, and their sizes come from a machine fact — the
**concurrency budget**: how many agents this machine can actually run at once, measured by tob
and enforced by it. Leif's vision (2026-11-25 dispatch): a machine with a budget of 7 holds
parties of 5, 3 and 4. On this Mac today the measured usable limit is about **4 agents at
once** (docs/AGENTS.md, measured on this Mac; GLM is best at one request at a time) — so this
machine's budget is smaller and its parties are sized accordingly. The 5/3/4 and 7 in the
vision are examples; the per-machine measurement is the design input. Neither number is a
constant in this design.

### 5.2 Quest assignment by size

One big quest → the largest party that fits (the 5-party in the vision example). Two
independent quests → two smaller parties in parallel within the budget (the 3- and 4-parties:
3 + 4 = 7, within the 7 budget of the example). tob never starts work that exceeds the budget:
it queues, or refuses loudly with what is missing (TOB-6).

### 5.3 The board is a real artifact agents read

`tob quest board` is the surface every agent — and the human — reads to see what is open. It
is a **read over the existing quest records** (docs/QUEST.md: `TOB_QUESTS`, the one authority —
no parallel ledger): every quest and side quest with its goal, kind, size, **scope tags**
(§5.5), state, **claim** (§5.4) and **reward class** (§5.6). The existing `tob quest list`
stays the plain listing; `board` is the same records rendered as the market — open first,
claims visible, blocked quests with their reason.

Board listing (illustrative — not a run; ids and state are examples):

```
$ tob quest board
OPEN
  q-20   quest   repo:tob risk:code                    unclaimed              reward: big
         "the party/team/role layer for tob 1.0"
  q-21   quest   repo:tob path:Sources/TobKit/ risk:code  claimed: party main-three 2h  reward: big
         "port the oMLX status surface to the provider-profile shape"
  q-21-1 side    repo:tob module:TobKit risk:docs       claimed: qwen 40m        reward: small
         "add --json to tob model list"
BLOCKED
  q-18   quest   repo:raven risk:security-critical  unclaimed              reward: big
         blocked: human gate pending — scope approval
DONE (recent)
  q-11   quest   done 2026-11-24
  q-10   quest   done 2026-11-24
```

The marketplace loop, end to end (designed — `tob quest board`, `claim`, `unclaim` and the
stale-claim sweep are 1.0 extensions; `tob quest` today has new/side/sub/list/handoff/loop/
log/done/sub-done/block only):

```mermaid
flowchart LR
    B["tob quest board / board --here (1.0 extension): open quests + side quests, scope tags, claims, status, reward class"] --> F["Filter: where I am (scope tags) + what I am good at (skill evidence vs the quest's role needs and risk class)"]
    F --> P["Pick a quest that fits the formation — a party, or a single character for a side quest"]
    P --> C["Claim: tob quest claim (1.0 extension) — exclusive per quest unless parallel seats declared; recorded on the quest record"]
    C --> K["Cast seats within the concurrency budget (or: a single character, no cast)"]
    K --> E["Execute; progress through the existing paths: log, sub-done, handoff, morning report"]
    E --> D["Done: tob quest done — or block with a reason; stale claims return to the board"]
```

### 5.4 Claiming — self-assignment on the existing quest record

An agent or a party **claims** a quest by assigning itself to it: `tob quest claim <id>` (a
1.0 extension of the existing `tob quest` family — the claim is a field on the quest record:
claimant, time, TTL; not a new store). **A claim never re-pins the quest's guild pin** — the
pin is fixed at creation, so a claimant standing in any checkout cannot move the policy
commit it will work under (§3). Once taken, **the quest is the claimant's and other
agents do not worry about it** — the board shows the claim, and the quest's own `loop` /
`handoff` / `log` records (docs/QUEST.md) are the only work surface for it.

- **Exclusive per quest, unless the quest declares parallel seats.** A quest that needs N
  workers at once (§5.1) declares parallel seats; then one party holds the quest and
  additional claims attach as *seats on the quest* under that party's lead. Without the
  declaration, one claimant per quest, full stop.
- **Releasing.** `tob quest unclaim <id>` (same extension) returns the claim to the board
  with a `log` line saying why. A stalled or expired claim returns the same way (§5.7).
- **The rest uses the existing verbs.** Completion is the existing `done` / `sub-done`;
  stalling is the existing `block <id> <reason>`; audit is the existing `log`. The claim
  vocabulary extends the quest system; it does not invent a parallel ledger — tob's quest
  records are the one authority.

### 5.5 Side quests and scope

Side quests (the existing `tob quest side`) are **smaller and scoped**: one domain, one
project, one folder, one module, or one risk class. Scope is a **tag on the quest record** —
set at creation (1.0 extension: `tob quest new` / `side` take scope flags):

| Tag | Shape | Meaning |
|---|---|---|
| `repo:` | a repo name | the quest lives in that repo |
| `path:` | a path glob | the quest touches files under that glob |
| `module:` | a module name | the quest is about one module |
| `risk:` | a risk class (§7) | the quest's risk class — a class, not a place |

**The `repo:` tag is the bare name the `tob projects` list resolves (registry semantics are a 1.0 extension)**; tob
resolves that name to the local clone, at pin time and at load, the same way (§3). A quest
with **no `repo:` tag** has no guild to pin: it resolves to the **shipped floor only**, with
the recorded warning the board and every load surface (§3).

**The board answers "what's in my area".** Standing in a repo, `tob quest board --here` shows
the open quests and side quests whose scope tags match that repo (repo tag, paths under the
checkout, or the module of the current directory) — the local market for the work at hand.
Agents and parties filter by **where they are** (the `--here` tags) and by **what they are
good at** (the character's skill evidence against the quest's role needs and risk class).
Display-only XP still never enters anything that decides dispatch (§6 step 3).

**Side quests are small enough for one.** A side quest is doable by a **single character or a
small party without a full cast**: smaller, faster, easier, and it needs no 5-party formation.
Big quests — the ones that need a full party and a human scope gate (§9.5) — and side quests —
the ones a character can claim and clear alone — are the two sizes the board advertises.

### 5.6 Rewards

Quests are big goals, **big XP**; side quests are smaller, **smaller XP**. "XP" here means the
ledger records the completed work produces, paid through the approved character layer's award
table (e.g. 40 per scoped task completed, 15 per review verdict — character layer §4): a big
quest simply completes more award-qualifying work items than a side quest. This doc adds **no
new XP numbers**, and XP stays **display-only** (character layer §4): it is shown on the
panel and the board, and it never enters a casting score or a claim.

### 5.7 Claim lifecycle (proposed default; OQ-10)

Proposed default: **claims carry a TTL, and a stale claim returns to the board.** A claim
whose TTL expires while the quest shows no recorded progress (no `log` line, no `sub-done`)
is stale: the board marks it, and the claim returns unclaimed with a `log` line recording the
expiry, so another party can take it. A claimant that is genuinely working keeps its claim by
the record's own freshness — **the quest log is the heartbeat**, not a separate watchdog. What
remains undecided: the TTL values per quest size, exactly what counts as progress, and
whether a party may transfer a claim instead of releasing it — open question OQ-10.

## 6. Casting — `tob party cast`

The algorithm:

1. **Inventory.** Read the machine store **and the user config**: the configured seats (the
   harness layer's Seat — agent runtime + model + provider profile + harness profile,
   `~/.config/tob/tob.toml` + `~/.config/tob/providers.toml`; provider doc §5.1, harness doc
   §5), the models' measured profiles (discovered by provider probes + the oMLX status
   surface), the characters, the machine facts (RAM, GPU, concurrency budget), and the
   quest's egress class (local-only, egress-allowed). Egress applies **before scoring** (§7).
2. **Filter.** Per party seat, drop every configured seat whose model fails a hard
   requirement: min context window (the profile's per-model window), read-only/write, tool
   permissions. Per edge, drop seat pairs that cannot reach the edge's minimum independence
   level. Per egress, drop seats bound to a cloud provider profile from a local-only quest —
   and from its review edges too, because the reviewed artifact travels to the reviewer.
   **The cast binds seats, not bare model ids**: egress, context limits, tool access and the
   launching runtime belong to a concrete configured seat, and the same model id can exist
   through a local and a cloud profile — the seat says which one. If the filter leaves a seat
   with no candidate, or an edge with no viable pair, the cast refuses loudly with what is
   missing (TOB-6) — except on a one-model machine, where the edge cannot be met by
   construction and the cast takes the **degraded path** instead of failing: a **recorded
   warning** names the edge, the substituted level-3 fresh-context, same-family review, and
   that the result is held for sign-off per the guild policy (§7, §8). A
   security-critical edge has no degraded path (§7): the cast fails with what is missing.
3. **Score.** Rank the survivors on the **measured profile** (context headroom over the
   requirement, rate, memory) plus **character affinity**: the fit between a character's
   evidence-fed skill levels and the role's soft preferences, plus a human pin (a character the
   user named for a seat pins to the front). **XP and level never enter the score** — the
   character layer's display-only rule is unchanged; a character's history may color its voice,
   not its dispatch.
4. **Fit.** Check the seated models *together*: summed memory footprint against machine memory
   with headroom (the headroom policy is open question OQ-6 — nothing is measured yet, so no
   number is stated), and the concurrency facts (a model that serves best one request at a time
   is not seated against a parallel seat in the same party).
5. **Budget.** The party's simultaneous seats fit in the concurrency budget minus what is
   already running on the machine.
6. **Assign.** Fill the **most constrained seat first** — the seat with the fewest candidates
   after the filter — with **backtracking**: an assignment that makes a later edge infeasible
   unwinds and tries the next candidate.
7. **Write.** The **pinned, editable party file**: which **configured seat** — its
   user-config name, a reference, not a copy of the configuration — and which character fills
   each party seat, the edges and their levels, the machine facts used, the cast timestamp.
   "Pinned" means the fill survives across spawns and invocations until re-cast or edited —
   the party does not re-roll.

   **The file has two halves, and they live in different places.** The **composition half** —
   which characters fill the party seats, the project context, tighten-only constraints — is
   editable through tob, or, for a project party, through the committed `.tob/party.toml` in
   the repo's normal review process. The **seat half** — which configured seat (and therefore
   which harness, provider profile and runtime) fills each party seat, with its binding
   digest (below) — is written only by tob, in the machine's pinned cast file
   (`~/.local/share/tob/parties/`, §3): it is **never committed, and never appears in a
   project file**. Seat selection stays user-level. A project file composes characters and
   context; a project file that names a configured seat — or anything that would select a
   harness or a provider — is refused at load (TOB-6). That is the §13 non-goal made
   concrete: harness doc §5 forbids a cloned repo from choosing which binary tob runs, and a
   seat reference in a committed file would choose it transitively.

   **The cast records the binding it pinned.** Next to each seat reference, the pinned file
   holds the seat's **binding digest**: the model + provider + harness tuple as resolved from
   the user config at cast time, hashed. **Before every spawn, tob re-validates the
   referenced seat against the current user config and compares the current binding to the
   recorded digest** — a renamed or deleted seat refuses loudly (TOB-6), and a same-name seat
   re-pointed between cast and spawn (a new model, provider or harness) is detectable: the
   refusal names the cast-time binding and the current one. The seat is re-picked (a fresh
   digest is recorded) or the cast fails. Provider resolution then takes origin and key_ref
   **together from the seat's bound profile** — the indivisible pair (provider doc §4, §5.1)
   — and the launch half from the seat's **distinct** `runtime` field (the agent runtime
   binary) and `harness` profile (the backend): per provider doc §5.1 and harness doc §5 the
   harness profile selects the backend — herdr or rune-shell — and does not supply the
   runtime.

   Every load re-validates; a machine-store file that breaks the rule stack is refused
   loudly (the machine stores are not for hand-editing — §3). A `tob party set-seat …`
   rewrite updates the seat half atomically and re-validates against the rule stack.

```mermaid
flowchart LR
    A["1 Inventory: models, profiles, characters, machine facts, budget, egress class"] --> B["2 Filter seats: hard requirements (min context, access, tools); edge levels; egress before scoring — a local-only quest stays local"]
    B --> C["3 Score: measured profile + character affinity (skill evidence, human pins); XP and level never enter"]
    C --> D["4 Fit: memory together with headroom; one-at-a-time models not seated in parallel"]
    D --> E["5 Budget: simultaneous seats within the concurrency budget minus what is running"]
    E --> F["6 Assign: most-constrained seat first, with backtracking"]
    F --> G["7 Write: the pinned, editable party file — composition half + seat half (seat references + cast-time binding digests, machine-only); every load and spawn re-validates and compares the digest"]
    F -. "infeasible: unwind, try the next candidate" .-> C
```

Cast report (illustrative — not a run; names and fits are examples, the budget line cites the
measured limit, docs/AGENTS.md):

```
$ tob party cast --shape three
seat      role              model                                    character   edge
lead      orchestrator      omlx/GLM-5.3-Flash-oQ4e-mtp             corvid-lead —
reviewer  primary-reviewer  omlx/Qwen4-35B-A3B-oQ6e-mtp             qwen        reviewer→worker: level 1 (different family)
worker    worker            omlx/Ternary-Bonsai-2.5-27B-mlx-2bit    bonsai      —
wrote ~/.local/share/tob/parties/main-three.toml (pinned; 3 seats within the measured budget ≈4, docs/AGENTS.md)
```

(Each model row in the report resolves through a configured seat — seat name, provider
profile, harness profile — and the pinned file holds those seat references, re-validated on
every spawn (§6 step 7); the report shows the models for a human.)

## 7. Review independence

Four levels, **recorded on every review**:

| Level | Definition | Counts as independent? |
|---|---|---|
| 1 | A different model family reviews the work | yes |
| 2 | Same family, **distinct weights** — a different model; a quant or context variant of the same weights (the 4-bit and 6-bit rows of one base model, docs/MODELS.md) is level 3, not level 2 | yes |
| 3 | The same model, in a fresh context, on the diff only | **no — never counted as independent** |
| 4 | No reviewer; deterministic checks only (fmt, lint, tests) | no |

- **Recorded on every review.** The review record — and the ledger evidence that pays its XP
  award (character layer §4: 15 per verdict) — carries the level, the reviewer's family and
  model, the reviewed seat's family and model, and, where level 3 is used, the mitigations. A
  review with no recorded level is a failed review, in the same class as an empty final message
  (harness doc §5, the unchanged orchestration invariants).
- **Unknown never counts as different.** A family is a fact from the shipped catalog or the
  measured profile — not a guess. A pair whose family relationship cannot be identified that
  way cannot claim level 1 or level 2 on "unknown": it is recorded as level 3 (a fresh-context
  review, never counted as independent) with the unknown relationship named, and it fails any
  guild minimum that requires independence. The same rule keeps level 2 honest: it is distinct
  *weights*, not distinct model ids.
- **The guild sets the minimum level per risk class.** The shipped floor names the default risk
  classes and their minimums; the guild refines the classes and may only **tighten** a
  minimum — keep it, or numerically lower the level (stricter, the table above) — never raise
  it, since a higher number is a weaker review (§4.1).
- **Solo machine: level 3 with mitigations, never silently skipped.** Solo means **one model
  on the machine** — the machine genuinely cannot seat a level-1 or level-2 reviewer. There,
  level 3 is allowed **only with recorded mitigations** — smaller diffs, tob-run deterministic
  checks, an earlier human gate. The record says level 3 plus the mitigation list. Where the
  guild's minimum is **stricter than level 3** — level 1 or 2, numerically lower on the table
  above — the work routes to a human sign-off (the quest `block` path with a reason,
  docs/QUEST.md, or a chough human gate) instead of a review. **A budget that forbids
  a second seat is not solo.** When the reviewer the edge needs exists on the machine but the
  concurrency budget is full, that is contention, not a solo machine: the review **queues**
  (§5.2 — tob queues work that exceeds the budget) and runs when a seat frees up. It is never
  downgraded to level 3 on budget grounds; review is sequential work, so the queue costs
  time, not independence.
- **Security-critical work demands level 1 with a frontier model.** The house rule for this Mac
  (Raven, AlgoChat crypto, keys, transactions go to a cloud frontier model) maps here: the
  seat binds an explicit cloud provider profile (amended TOB-5; provider doc §5.1 — never a
  silent default). If the machine cannot meet the requirement — no cloud profile configured, or
  the quest is local-only — **tob stops and says so**: what is missing and what a human must do.
  No silent downgrade, no level-3 substitute.
- **Cloud-only:** budget and rate limits replace memory as the constraint — there is no local
  memory fit; scoring uses the rates and cost budgets of the bound profiles.
- **Mixed: data-egress rules apply before scoring.** A quest's egress class filters seats — and
  review edges, since the artifact travels — before any scoring runs: a local-only quest stays
  local end to end, reviewers included.

## 8. Degenerate machines

| Case | Casting | Review independence | What tob says |
|---|---|---|---|
| **One model** | The party's seats run **sequentially** (the concurrency fact for a single-model machine is one at a time); edges that demand level 1 or 2 cannot be satisfied by construction, so the cast takes the **degraded path** (§6 step 2) — the cast report and the session record carry a **recorded warning** naming the edge and the substituted review, which runs fresh-context, diff-only, by the same model, recorded as **level 3, same family**, never labeled as a level it is not. The cast proceeds as degraded-only, never silently | level 3 with recorded mitigations; **guild policy decides** whether the result waits in **pending sign-off** (the quest is `blocked` with the reason) or requires an **explicit human sign-off** before it counts | "Degraded cast: one model on this machine; reviews are same-family (level 3, mitigated); the result is held for sign-off." |
| **Cloud-only** | Every seat binds an explicit cloud profile (TOB-5: never a silent default); the constraint set is rate + cost budget, not memory | Level 1 is reachable across cloud model families; the frontier-model rule for security-critical work is satisfiable | The per-party budget line; egress declared per seat |
| **Mixed** | Local seats first; cloud seats only where the quest allows egress | Egress rules apply **before scoring**: a local-only quest keeps its reviewers local too (the diff travels to the reviewer); a cloud frontier reviewer may close a level-1 edge on an egress-allowed quest | "Local-only quest: N cloud models excluded before scoring." |

A full budget is not a degenerate machine: the models exist, so the work **queues** (§5.2,
§7) and its independence level is never downgraded while it waits.

## 9. Driving agents: the `tob agent` surface

Leif's 2026-11-25 addition to this quest, specified here as a first-class section. It builds on
the approved Harness trait (harness doc §2: `spawn · send · read · wait · ls · kill`) and
changes nothing in it.

### 9.1 The backend is hidden

The user-facing surface is `tob agent <name> …` and `tob agent party <party> …`. All driving
goes through the **approved Harness trait**, so the backend is pluggable: **herdr first** (the
default on this Mac), **rune-shell second** (the adopted second backend, harness doc §3.2),
others later. No agent-facing command touches a backend directly — harness doc §4 already
requires that commands consume the trait exclusively, and this surface obeys it. The raw Herdr
passthrough (`tob hc`) is retired (TOB-15): it refuses plainly and points at the native verbs;
the `hc` binary itself stays installed for the surfaces that remain on it (attach, keys, and the
q-14-1 inventory step-7 residue). It was never the interface.

### 9.2 Agent commands

| Command | Behaviour (through the trait) |
|---|---|
| `tob agent <name> do quest <id>` / `tob agent <name> start quest <id>` | Assign a quest to a seated agent: if the seat is not running, `spawn` it through the trait with the rendered template (§2.5) and **consume the launch handle** — wait for the launch turn (it is itself a turn, harness doc §2) — before the send; then `send` the quest goal + context as a turn and record the turn handle in the session record |
| `tob agent <name> status` | Live session state via `read`/`wait`: state, the last turn's outcome (a turn tob never waited on is reported `.unobserved` — the trait's honest outcome, harness doc §2.1), plus the character's stored history (works offline, character layer §5) |
| `tob agent <name> send <text>` | One turn of input; returns the turn handle. The caller waits on the handle; retrying `wait` never resends (harness doc §2.1, the A2 durable-turn-handle rule) |
| `tob agent <name> stop` | `kill` — idempotent; the backend decides graceful vs force (harness doc §2.1) |

Background by construction: the detached-supervisor ownership model (harness doc §2.2) means a
session outlives the one-shot CLI call that started it; a later `tob agent <name> status`
reconnects to the recorded turns. `<name>` resolves character → cast seat (the party file) →
live session (the trait's `ls`). A name with no seat is a plain error (TOB-6).

### 9.3 Party as council

**Shipped today (party-cast-1 + agent-safety-1): the advisor poll.**
`tob council party <party> "<message>"` fans the message out
to the party's advisor seats in turn under **one shared deadline** (`--deadline`, default 600 s):
spawn-if-needed consuming the launch handle before each send, one send per advisor, verdict
files plus a disagreement line, honest error/timeout outcomes, and a non-zero exit when the
round produces no verdict. **It has no quest board, no lead turn and no decision** — an
advisor poll, not a council (Sources/tob/Commands/Agent.swift, Sources/TobKit/Council.swift).
Leif's recorded decision (party-cast-1): the council with lead turns waits for the quest board.

**Designed below, not shipped:** the full council — lead speaks last, dispatch plan — is the
§9.3 design that lands with the quest board (§5.3–5.5). The subsections that follow describe
that designed protocol; until the board ships, the advisor poll is the §9.3 stand-in.

#### The designed council — `tob council party <party> "<message>"`

Convene the party. The council reads the **quest board** first — the open quests and side
quests in the party's area (§5.3–5.5) — and the round decides which quest, or side quest,
fits the formation. The protocol, specified:

- **Who speaks, in what order.** The members speak **first** — the **reviewers** each flag
  risks, then the **workers** each claim tasks — and the **lead speaks last**: it receives the
  convening message, hears every position, and in its one final turn synthesizes the risks
  and the claims into the dispatch. Fixed order, role-determined. (A lead that framed first
  would spend its only turn before the risks and claims arrived, and could not synthesize and
  dispatch in one round; the round ends on the lead's turn.)
- **What bounds the round.** **One exchange per member** — one `send` per member, then wait on
  that member's turn handle, in order. The wait's bound is the **conductor's deadline**: the
  trait's `wait(turn, timeout)` takes the conductor's own bound (harness doc §2.1), and the
  round sets **one shared deadline for the whole round** — every member's wait, in order,
  runs against it, rather than a per-member guess. An earlier member can spend it: a member
  that has not produced its turn by the deadline — or for which the deadline is already spent
  when its turn would start — is recorded with its honest outcome (timed out / `.unobserved`,
  never invented) and the round proceeds to the next member, until the lead, or until the
  deadline is spent. **A settled terminal can still hold an unfinished turn** — settle (quiet
  after the send echo) is not done (harness doc §2.3): a quiet screen is not a finished turn,
  so the round waits on the turn's recorded outcome, not on the screen going quiet. No open
  threads, no free-for-all, no second pass: **a council, not a meeting.** The round is quick
  by design; a follow-up round, if ever allowed, is one of the open questions (OQ-5).
- **Consuming the launch handle.** A member that is not running is `spawn`ed through the
  trait first, and `spawn` returns the **launch turn's handle** (the initial task is itself a
  turn, harness doc §2). The protocol consumes that handle — waits for the launch turn —
  **before the member's council `send`**: a send to a booting agent can be dropped (harness
  doc §3.2). Per member the order is spawn → launch handle settles → one exchange → next
  member; no member's send goes out before the previous member's wait is recorded.
- **The outcome, when the lead's turn completes.** The lead's final turn is the **dispatch
  plan** — synthesis and dispatch in one: who does what, which subquests, which review edges
  apply. **Members whose turns timed out or were never observed are excluded from the
  dispatch** — a plan cannot assign work to a member that never spoke; the record names them
  and why. The lead then **dispatches** — spawns and sends the dispatched members through the
  trait, within the budget — and executes its own role's work only. It never writes product
  code (the orchestrator invariant, harness doc §5): the plan names the workers who implement.
- **The no-lead-turn path.** If the lead never completes a turn — its wait timed out, the
  shared deadline was spent by earlier members before the lead's send, or the lead was never
  spawned — **no dispatch happens**: the plan is the lead's synthesis, and a synthesis the
  lead never produced cannot be invented or lifted from a member's turn. The convening is
  recorded as **failed** — the quest log entry (the record, below) writes what exists: the
  message, who spoke in what order, each member's position, the timeouts, and `no lead turn —
  convening failed, no dispatch`. No quest is assigned from the round, and if the party had
  claimed a quest for the convening (§9.4), the claim **returns to the board** — `tob quest
  unclaim` with a `log` line naming the failed convening (§5.4) — so another party, or the
  human, can take it. The quest is unclaimed, not `blocked`: the failure is a retryable
  mechanism, not a decision owed to a human (blocking is for a pending gate, §9.5). The
  members' positions stand as recorded; the log entry is the recovery surface for the next
  convening.
- **The record.** The deliberation is written as a **quest log entry** (the quest records'
  `log` operation, docs/QUEST.md: the message, who spoke in what order, each member's position,
  the timeouts, the plan — or, on the no-lead-turn path, the members' positions plus the
  failed-convening record and no plan) and feeds the **morning report** (character layer §7:
  party status, quest log).

```mermaid
flowchart LR
    M["tob council party (party) (message) — designed (the shipped advisor poll stops after the member exchanges; no lead turn, no dispatch)"] --> S["Spawn members not running; consume the launch handle (wait the launch turn) before the first send"]
    S --> R["Reviewers flag risks — one exchange each, bounded by the shared conductor's deadline"]
    R --> W["Workers claim tasks — one exchange each"]
    W --> P{"Lead speaks last: synthesizes risks + claims into the dispatch plan (the lead writes no product code)"}
    P -->|"lead turn completes"| Q["Quest log entry + morning report (timed-out members named, excluded from dispatch)"]
    P -.->|"no lead turn: timed out / deadline spent"| F["Failed convening: the members' outputs are logged — no plan, no dispatch; a claimed quest returns to the board (§5.4)"]
    Q --> D["Dispatch through the trait: spawn/send per dispatched member, within the budget"]
    D --> X["Execution; progress through the existing report paths"]
```

### 9.4 "start quest" onto the board (designed — the board, claim and unclaim verbs are 1.0 extensions; `tob quest` today has no board/claim/unclaim)

`tob council party <party> start quest <id>` maps onto the quest board (§5):

1. **Cast within the budget.** The party casts its own seats for this quest (§6). A cast that
   does not fit the concurrency budget refuses loudly with what is missing; nothing spawns over
   budget.
2. **Claim on the board.** The party **claims** the quest (`tob quest claim`, §5.4) — the
   claim is the assignment, recorded on the existing quest record with a log line naming the
   party. No new store.
3. **Report through the existing paths.** Progress goes to the quest log, the morning report,
   and the `hc` report to the dispatcher of the record. No new reporting surface.

### 9.5 Human gates

The council deliberates; it does not approve. **A human gate still applies before a big quest
starts**: scope approval is a human decision (a chough change approval, a chough human gate),
and a party — or its lead — cannot record, infer or stretch it (the house rule on recorded
decisions; the character layer's counterparty rule). Where the gate is pending, the quest is
`blocked` with the reason (docs/QUEST.md), and tob says exactly what is needed (TOB-6). Which
quest sizes and risk classes require the gate *before start* rather than at the first diff is
open question OQ-4.

## 10. What this feeds

- **The character panel's party line** (character layer §5): the party store is now the durable
  source of "which party a character is cast to"; the panel reads the party store plus live
  quest state.
- **The morning report** (character layer §7): party status, quest board, council outcomes,
  held-for-sign-off results.
- **Rook** (docs/ARCHITECTURE.md, "rook on tob"): a party is a team; a match reads the
  character panels and writes ledger history.
- **The evidence ledger** (character layer §6): review records with their independence levels,
  council dispatch plans, and quest assignments feed the ledger the character layer specifies.
  The award table is unchanged.

## 11. How this fits design batch 1

| From design batch 1 | This doc assumes | Changes? |
|---|---|---|
| The Seat (provider doc §5.1, harness doc §5) | The seat is still runtime + model + provider + harness; the party layer adds the rendered template as the task-side content of a spawn | no |
| The Harness trait (harness doc §2) | All driving in §9 consumes the trait exclusively; the settle/done distinction bounds the council round | no |
| Provider resolution + amended TOB-5 (provider doc §4, §5.1) | Egress is the seat-binding model: local-only quests stay local, cloud seats are explicit per-seat profiles | no |
| Character layer (q-10) | Extended by the voice-only constraint (§2.4); XP stays display-only and never enters casting; the panel is unchanged, its party line gains a durable source | additive |

One named touch-point: the character layer §5 calls a party "quests with 2+ assigned workers
(from `tob quest` state)". This doc makes the **formation** (recipe + cast file) the durable
noun and treats a quest crew as a formation — or a sub-formation — dispatched to the quest. The
panel's party line reads both (durable cast + live quest state). Flagged here, not a
contradiction; see OQ-1's companion note in the open questions.

## 12. Open questions (for Leif)

- **OQ-1 (precedence) — RESOLVED 2026-11-25 by Leif's stated intent in chat.** The rule-key
  chain is shipped ← guild ← global ← project: **the project is most specific and wins over
  the user's global**, on the git-config precedent (system → global → local); the guild stays
  closest to the floor (repo policy, travels with the repo, tightens for everyone); rules
  still only tighten downward — a project can never loosen the guild or the global (§4.1).
  Note kept: the character layer's "parties are quests with 2+ assigned workers" reads as the
  live-crew view this doc keeps alongside the durable formation.
- **OQ-2 (hand-editing).** Machine-store party files are tob-only; the project
  `.tob/party.toml` is hand-committed through the repo's normal review process. Confirm both
  halves.
- **OQ-3 (surface naming).** `tob agents` / `tob agents show <name>` (roster/sheet) vs the
  character layer's `tob agent status` / `--panel`: one renderer — pick the final names in the
  implementation slice.
- **OQ-4 (gates).** Which quest sizes and risk classes require a human gate before start
  (scope approval), versus at the first diff?
- **OQ-5 (council rounds).** One round by design; may the lead request exactly one follow-up
  round (still bounded, still recorded)?
- **OQ-6 (memory headroom).** Nothing is measured yet. The bench slice decides the headroom
  policy; until then, casting reports the footprint sum without a pass/fail verdict.
- **OQ-7 (budget definition).** What counts as the concurrency budget — the measured usable
  limit (≈4 on this Mac, docs/AGENTS.md) or a larger physical figure? And whether the vision's
  7 (2026-11-25) describes a target for a future machine rather than this one.
- **OQ-8 (template mirror).** Keep `herdr-templates/` as a generated artifact, or retire it
  once rendered templates ship?
- **OQ-9 (rule bundle updates).** The update mechanism for the shipped rule bundle: drafted in
  the repo, versioned, human-approved at each release, shipped in the binary.
- **OQ-10 (claim lifecycle).** Proposed default (§5.7): claims carry a TTL; a stale claim (TTL
  expired with no quest-log progress) returns to the board unclaimed, with a log line. Open:
  the TTL values per quest size, exactly what counts as progress, and whether a party may
  transfer a claim (re-claim) rather than release it.

## 13. Non-goals

- **No multi-machine federation.** Rook's network protocol is rook's design
  (docs/ARCHITECTURE.md); this doc is one machine with a per-machine store.
- **No new XP numbers.** The approved character layer's table is the award table; quests earn
  through it.
- **No lifecycle changes.** Chough remains the change lifecycle; parties drive agents and
  record into the existing stores (quest records, the ledger, session records).
- **No per-project harness or provider selection.** Harness doc §5 forbids a cloned repo from
  choosing its harness; provider doc §4 has no global selection. The seat half of a party file
  — configured seats and binding digests — is machine-level only and never committed (§6
  step 7).
- **No hand-edited templates as the working mechanism.** Templates are generated at spawn; the
  migration seed (§2.5) is the only hand-maintained input.
- **No new reporting surface.** Progress goes through the quest log, the morning report, and
  the dispatcher report.
- **No implementation.** `Sources/` is untouched; the backend is herdr now and rune-shell later
  per the harness doc's adopted sequencing.
