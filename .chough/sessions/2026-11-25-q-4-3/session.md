---
kind: session
id: 2026-11-25-q-4-3
aliases: [q-4-3]
objective: "tob vault index: YAML-quoted front-matter titles (title: \"X\") index as X, without the quotes"
intent_scope: ""
modules: []
stage: done
stage_status: active
iteration: 1
callers: []
native_change: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
pr: ""
criteria: [TOB-1]
requirements: [REQ-vault-12]
cases: [TC-vault-index]
design: []
files: []
observations:
  - 2026-11-25-tc-vault-index-592b10
  - 2026-11-25-q43-real-path-quoted-title
  - 2026-11-25-q43-red-proof-quoted-title
  - 2026-11-25-tc-vault-index-601e4f
  - 2026-11-25-tc-vault-index-25f6f7
bugs: [2026-11-25-vault-case-bindings-use-the-cargo-test-adapter-in-a-swift]
blockers: []
waiting_on_human: []
run_consents: []
next: Continue done
title: "vault index titles: YAML quotes dropped"
summary:
  - "A front-matter title in surrounding YAML quotes (title: \"X\" or title: 'X') indexed with the quotes. frontMatterTitle now strips one matching pair, leaving unquoted and unbalanced values untouched, and an empty quoted value falls back to the file-name rule. Verified: new test red before (quotes kept) and green after, end-to-end indexEntries check, suite 145/145, and a real-path run of the built CLI writing '- [Quoted Real](inbox/quoted.md)'. The delta was rebased onto the canonical REQ-vault-12 as materialized by the declared dependency q-4-2 (no requirement text changed by the rebase) and re-approved through the same relay. All three q-4 definitions are now shipped to done."
---
# tob vault index: YAML-quoted front-matter titles (title: "X") index as X, without the quotes

## Goal

tob vault index: YAML-quoted front-matter titles (title: "X") index as X, without the quotes

## Where it stands

- recorded leif's relayed definition approval via chough change approve (REQ-cli-071)
- T1-T5: frontMatterTitle now strips one matching pair of YAML quotes (double or single) from the title value, leaving unquoted and unbalanced values untouched; new test testFrontMatterTitleDropsSurroundingYamlQuotes (double, single, unquoted, unbalanced both directions, empty pair, end-to-end indexEntries); swift build + swift test green (145/145); red proof: with the fix stashed the test fails with '"X"' / "'X'" / '"Quoted Note"'; real-path run of the built CLI (scratch vault, title: "Quoted Real" note) writes the index line '- [Quoted Real](inbox/quoted.md)'; docs/VAULT.md index bullet and changelog.d entry written
- test stage: suite 145/145 (project gate); TC-vault-index recorded not-run through its cargo-test adapter (observation linked to the adapter bug) and its bound test testSyncRebuildsIndexAndCommitsNewNote run directly and passing; real-path and red proof recorded as evidence

## Decisions and why

- decided: q-4-3 scope approved by leif (words: 'Approve now, renumber at merge'; pi chat t14z batch interview 2026-11-25T19:40Z, relayed via hc t14z dispatch) because the approval was already recorded natively via the chough change approve relay (REQ-cli-071, actor leif, delta digests pinned); the gate is withdrawn after the native step it drives ran, not for lack of a decision
- 0xLeif decided "Implementation review of index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x": "Approve now, renumber at merge" (pi chat t14z batch interview, 2026-11-25T19:40Z, Leif's 'Approve now, renumber at merge (Recommended)' answer covering the dogfood definitions; implementation and ship to done directed by the orchestrator via the hc t14z dispatch to worker t194); recorded by pi-t194 (Qwen3.8-27B-oQ6e-mtp); a relayed claim, not authenticated; ran specsync change review index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x as 0xLeif with verdict pass

## What was verified

- [Ran cargo test --locked --test VaultTests -- --exact testSyncRebuildsIndexAndCommitsNewNote for TC-vault-index: not-run (exit 101, tests run 0).](evidence/2026-11-25-tc-vault-index-592b10.md)
- [built CLI against a scratch vault root: note with front matter title: "Quoted Real" in agents/inbox; the CLI's vault index wrote agents/index.md listing '- \[Quoted Real\](inbox/quoted.md)' (quotes dropped); pre-fix the same note indexed as '\["Quoted Real"\](inbox/quoted.md)'](evidence/2026-11-25-q43-real-path-quoted-title.md)
- [with the fix stashed (old raw-value return), testFrontMatterTitleDropsSurroundingYamlQuotes fails: "X" != X, 'X' != X, "Quoted Note" != Quoted Note; fix restored from stash, test green](evidence/2026-11-25-q43-red-proof-quoted-title.md)
- [Ran cargo test --locked --test VaultTests -- --exact testSyncRebuildsIndexAndCommitsNewNote for TC-vault-index: not-run (exit 101, tests run 0).](evidence/2026-11-25-tc-vault-index-601e4f.md)
- [Ran cargo test --locked --test VaultTests -- --exact testSyncRebuildsIndexAndCommitsNewNote for TC-vault-index: not-run (exit 101, tests run 0).](evidence/2026-11-25-tc-vault-index-25f6f7.md)

## Open threads

## Timeline

- 2026-11-25T18:58:41Z · start · intent → intent · tob vault index: YAML-quoted front-matter titles (title: "X") index as X, without the quotes ^t-4bbebb
  - revision: f56ceba0a253588dc6e68e96f4d3349b9589f132
  - by: unknown agent (hc t194)
- 2026-11-25T18:58:41Z · advance · intent → design ·  ^t-9a930f
  - revision: f56ceba0a253588dc6e68e96f4d3349b9589f132
  - by: unknown agent (hc t194)
- 2026-11-25T18:58:41Z · skip · design → plan · CLI-only change: an index title string; no visuals or interactions change ^t-7656d8
  - revision: f56ceba0a253588dc6e68e96f4d3349b9589f132
  - by: unknown agent (hc t194)
- 2026-11-25T19:02:45Z · gate-opened · plan → plan · Scope approval of index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x ^t-efb3f3
  - native_change: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
  - revision: f56ceba0a253588dc6e68e96f4d3349b9589f132
  - holds: plan
  - drives: approve
  - by: unknown agent (hc t194)
- 2026-11-25T20:07:15Z · gate-closed · plan → plan · Scope approval of index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x ^t-e17331
  - native_change: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
  - revision: 4dcd89a338950553767f8df826b32cf94db3dbee
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T21:05:35Z · direct-native-write · plan → plan · index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x's lifecycle records changed outside Chough: state.json changed; state stays draft ^t-638464
  - native_change: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
  - revision: 3b325caf67e59bd1a11330dc1620ac60fecd9162
  - direct_write:
    - change: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
    - files:
      - state.json: changed
    - before_state: draft
    - after_state: draft
  - by: unknown agent (hc t194)
- 2026-11-25T21:05:35Z · advance · plan → build · native:approved ^t-19e2a3
  - native_change: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
  - gate: native:approved
  - revision: 3b325caf67e59bd1a11330dc1620ac60fecd9162
  - by: unknown agent (hc t194)
- 2026-11-25T21:08:42Z · advance · build → test · native:approved ^t-53ed88
  - native_change: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
  - gate: native:approved
  - revision: 3b325caf67e59bd1a11330dc1620ac60fecd9162
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T21:09:51Z · advance · test → accept · native:approved ^t-05bd8d
  - native_change: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
  - gate: native:approved
  - revision: 3b325caf67e59bd1a11330dc1620ac60fecd9162
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T21:10:07Z · gate-opened · accept → accept · Implementation review of index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x ^t-474183
  - native_change: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
  - revision: 3b325caf67e59bd1a11330dc1620ac60fecd9162
  - holds: accept
  - drives: review
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T21:14:31Z · gate-closed · accept → accept · Implementation review of index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x ^t-a74921
  - native_change: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
  - revision: 3001666237424cfb7601d952d576fda0434854cd
  - relayed_by:
    - decided_by: 0xLeif
    - words: Approve now, renumber at merge
    - where: pi chat t14z batch interview, 2026-11-25T19:40Z, Leif's 'Approve now, renumber at merge (Recommended)' answer covering the dogfood definitions; implementation and ship to done directed by the orchestrator via the hc t14z dispatch to worker t194
    - recorded_by: pi-t194 (Qwen3.8-27B-oQ6e-mtp)
    - native: specsync change review index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
    - actor: 0xLeif
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
- 2026-11-25T21:14:32Z · advance · accept → done · native:archived ^t-3b128f
  - native_change: index-titles-drop-surrounding-yaml-quotes-title-x-indexes-as-x
  - gate: native:archived
  - revision: 3001666237424cfb7601d952d576fda0434854cd
  - by: pi-t194 (Qwen3.8-27B-oQ6e-mtp, hc t194)
