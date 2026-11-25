---
id: pi-image-cancels-the-whole-spawned-process-group-on-esc-and-on-timeout-so-every-descendant-of-the-generation-stops
state: verifying
type: feature
base_commit: 4f2dfd76e7467ee80cf91269dd49c39b3c554d4c
---

# Pi /image cancels the whole spawned process group on Esc and on timeout, so every descendant of the generation stops

## Intent

Pi /image cancels the whole spawned process group on Esc and on timeout, so every descendant of the generation stops

## Affected Canonical Specs

- `pi`

## Acceptance Criteria

- On Esc (the abort signal) or the 20-minute timeout, the /image extension signals the whole process group of the spawned 'tob image generate' — not just the direct child — so every descendant (the Python generation child, any nested helper subprocess) stops and the GPU work stops with it. The command resolves with the killed flag (timeout: code 124) and the UI still notifies 'Image cancelled'; a child that exits 0 on its own is unchanged (no signal sent, code 0, killed false); if the group is already gone (ESRCH) the kill falls back to the single child instead of throwing; on platforms where group signalling is unavailable the single-child kill keeps working. The extension test (node --test) spawns a fake command whose own child keeps running, fires abort and separately the timeout, and asserts both the direct child and its grandchild are dead, plus a normal-exit case that sends no signal.

## No-spec Rationale

Not applicable
