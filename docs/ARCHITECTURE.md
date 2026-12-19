# tob architecture

Mermaid diagrams of tob's architecture, the direction set by Leif on
2026-11-24, and how the pieces map to the rest of CorvidLabs. tob is the
conductor: the user-facing orchestrator tool. Everything under it is a
pluggable backend.

## The stack

tob is the tool the human (and agents) talk to. AI providers and harnesses
are both pluggable profiles underneath it.

```mermaid
flowchart TB
    subgraph user["Human + agents"]
        H["👨‍💻 Leif"]
        A["🤖 local agents (Pi, orchestration)"]
    end

    subgraph tob["tob — the orchestrator tool"]
        CLI["tob CLI<br/>(quests · parties · agent status<br/>vault · context · dashboard)"]
        RPG["Character layer<br/>profiles: level · xp · skills · stats<br/>(evidence-fed, #33)"]
        ORCH["Orchestra seats<br/>orchestrator · reviewers · checker · worker"]
    end

    subgraph providers["AI provider layer (#34)"]
        P1["oMLX (local, default)"]
        P2["Ollama / llama.cpp"]
        P3["Cloud APIs (key-ref only)"]
    end

    subgraph harness["Harness layer (#35)"]
        T["Harness trait<br/>spawn · send · read · wait · ls · kill"]
        HB["herdr backend<br/>(default here)"]
        RB["rune backend<br/>(Swift port, #74)"]
    end

    subgraph backends["Real machines"]
        HC["herdr-core<br/>visible terminals"]
        RS["rune session engine (Swift)<br/>send-and-settle · screen render"]
        OMLX["oMLX server<br/>127.0.0.1:8000"]
    end

    H --> CLI
    A --> CLI
    CLI --> RPG
    CLI --> ORCH
    ORCH --> providers
    CLI --> T
    T --> HB
    T --> RB
    HB --> HC
    RB --> RS
    P1 --> OMLX
```

## Harness trait detail (#35)

tob's agent commands never talk to a specific harness. They talk to one Swift
protocol; herdr and rune implement it. Selection is a profile, like AI
providers.

```mermaid
flowchart LR
    subgraph tobcmds["tob agent commands"]
        AS["tob agent status"]
        Q["tob quest sub"]
        PA["tob party / tob council"]
        RK["rook matches (future)"]
    end

    T["protocol Harness<br/>spawn(name, task, cwd, opts) -> (SessionID, TurnHandle)<br/>send(session, text) -> TurnHandle<br/>read(session) -> Transcript<br/>wait(turn, timeout) -> Outcome<br/>ls() · kill(session)"]

    subgraph impls["backends"]
        direction TB
        HERDR["HerdrHarness<br/>(hc agent loop)"]
        RUNE["RuneHarness<br/>(Swift port, shipped #74)<br/>in-process PTY session"]
        PTY["PlainPTY (planned)"]
    end

    AS --> T
    Q --> T
    PA --> T
    RK --> T
    T --> HERDR
    T --> RUNE
    T --> RUNEE
    T --> PTY
```

### Why rune matters for the public story

| Need | herdr | rune (Swift port, shipped #74) |
|---|---|---|
| Visible terminals for humans | ✅ its strength | ❌ |
| Agent drives an agent, synchronously | turn-based reads | ✅ send-and-settle |
| Clean transcripts (no repaint noise) | raw stream | ✅ screen render (361 KB → 1.1 KB measured) |
| Human attach / take over | ✅ live terminal | ✅ attach + Ctrl-] |
| Install without herdr | ❌ requires hc | ✅ no external binary |

## Character layer (#33, quest q-10)

Every stat is computed from evidence with provenance. The RPG is honest:
levels are earned by measured work.

```mermaid
flowchart LR
    subgraph evidence["Evidence sources"]
        CS["chough session records<br/>(stages, gates, verdicts)"]
        RV["review verdicts<br/>(pass/block per reviewer)"]
        SC["scorecard rows<br/>scores.jsonl (#13)"]
        TS["test results<br/>(swift/cargo, CI)"]
        RM["rook matches (future)"]
    end

    XPE["XP engine<br/>(weights per evidence kind)"]

    subgraph character["Character panel"]
        LVL["level"]
        SK["skills<br/>(review · tests · process · writing)"]
        ST["stats<br/>(accuracy · throughput · discipline)"]
    end

    CS --> XPE
    RV --> XPE
    SC --> XPE
    TS --> XPE
    RM --> XPE
    XPE --> LVL
    XPE --> SK
    XPE --> ST
    ST --> PANEL["tob agent status"]
```

## Provider layer (#34, quest q-11)

Local-first identity; any AI as a profile. Keys are references, never literals.

```mermaid
flowchart LR
    subgraph cfg["~/.config/tob/providers.toml"]
        PR["name · base_url<br/>api_key_ref (Keychain)<br/>models + context windows"]
    end
    SEL["selection:<br/>seat-bound profiles only<br/>(no env override, no global use)"]
    subgraph ai["AI endpoints"]
        OMLX["oMLX local"]
        OLL["llama.cpp (OpenAI-compatible)"]
        CLD["cloud (OpenAI-compatible)"]
    end
    FEAT["feature detection:<br/>ComfyUI · Kokoro · oMLX orchestra<br/>present = on, absent = graceful skip"]
    PR --> SEL
    SEL --> ai
    ai -.-> FEAT
```

## rook on tob (planned — document now, build later)

rook is the multiplayer game; tob is the character sheet and quest engine
both use. Parties are quest teams; matches read profiles and write history.

```mermaid
flowchart TB
    subgraph tobA["tob on this Mac"]
        PA1["party (3 agents)"]
        PR1["profiles / character panels"]
    end
    subgraph tobB["tob on a second machine"]
        PB1["party (3 agents)"]
        PR2["profiles"]
    end
    subgraph rook["CorvidLabs/rook"]
        MATCH["match.toml"]
        JUDGE["judge (different model family)"]
        REC["evidence records"]
    end
    NET["network-first protocol<br/>(per-host governors)"]
    PA1 --> MATCH
    PB1 --> MATCH
    PR1 --> JUDGE
    PR2 --> JUDGE
    MATCH --> NET
    JUDGE --> REC
    REC --> PR1
    REC --> PR2
```

## CorvidLabs: tob's place in the flock

```mermaid
flowchart TB
    TOB["🐦 tob<br/>the conductor"]
    subgraph process["Process lab"]
        CH["chough — lifecycle"]
        SS["spec-sync — contracts"]
        FL["fledge — workflows"]
        JD["jackdaw — review game"]
    end
    subgraph infra["Under tob"]
        HD["herdr-core"]
        RN["rune"]
        OM["oMLX"]
    end
    subgraph play["Play lab"]
        RK["rook — PvP arena"]
        MD["3md arcade"]
        PO["Podo"]
    end
    TOB --> process
    TOB --> infra
    TOB --> play
    CH -.->|gates| TOB
    HD -.->|terminals| TOB
    RN -.->|sessions| TOB
    OM -.->|models| TOB
```

## Status (2026-12-05)

| Piece | State |
|---|---|
| Character layer (#33) | character panel v0 shipped (roster + scorecard sheets); ledger + live-state column later |
| Provider layer (#34) | slice 1 shipped (#81, #83): ProviderRegistry + `tob providers list\|test`; seat machinery and template rebinding deferred |
| Harness trait + rune port (#35) | shipped (#74): the six-op trait, HerdrHarness, and the Swift rune backend (`tob agent` + `tob harness run`); PlainPTY planned |
| Portfolio plan (site#646) | audit in flight — worker w-q12-portfolio |
| rook | spike part 1 shipped; part 2 queued |
| Focus today | **tob**: provider profiles shipped and released (0.7.0); next: the front-door rule (tob owns agent driving and queuing; no direct backend calls — Leif, 2026-12-05, vault note 2026-12-05-tob-is-the-front-door-leif-decision) |
