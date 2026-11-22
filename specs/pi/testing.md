---
spec: pi.spec.md
---

# Pi — testing

## Automated tests

The automated suite is `pi-extensions/tob.test.ts`, run with **`fledge run test-pi`** (command: `node --test pi-extensions/tob.test.ts`). It runs under Node's built-in test runner with a fixture dump-help tree and a fake `pi` host — no live `tob` binary, no Pi runtime. It covers `pi-extensions/tob.ts` only; `pi-extensions/omlx-status.ts` and `pi-extensions/context-usage.ts` have no automated tests today.

Automated coverage of the module's REQ ids (`REQ-pi-1` … `REQ-pi-7`):

- REQ-pi-1 — covered by the `splitArgs` node tests (`splitArgs turns an argument string into argv tokens`, `splitArgs honors double and single quotes`, `splitArgs forwards the end-of-options marker`).
- REQ-pi-2 — **not covered** by an automated test (the bare `/tob` picker built from the dump is untested; only `/tob` argument completion and the image/voice exec handlers are tested).
- REQ-pi-3 — covered by the completion tests (subcommand walking such as `omlx st` → `omlx status `, flag completion, option-value completion, the `--opt=value` form, positionals-before-options, `--` suppression, `--version`/`--help` filtering, dump-retry-after-failure) and the `CompletionItem` test.
- REQ-pi-4 — covered by the parse tests (`parseImageModels`, `parseImageArgs` incl. unknown-option/missing-value errors) and the `/image` exec-argv tests (`/image a cat`, `--out` carry-through, `--` before the prompt).
- REQ-pi-5 — covered by the parse tests (`parseVoiceArgs`, `parseVoiceNames`) and the `/voice` exec-argv tests (`/voice hello --voice Daniel`, picker path).
- REQ-pi-6 — **not covered** (the `/omlx` live overlay lives in `pi-extensions/omlx-status.ts`, which has no automated tests).
- REQ-pi-7 — **not covered** (the `/context` and `/usage` extensions live in `pi-extensions/context-usage.ts`, which has no automated tests).

## Manual QA

Short concrete flows, tied to the REQ ids:

- [ ] `fledge run test-pi` passes after `fledge run install` (the installed copy is what runs, but the tests run against the repo copy) (all of REQ-pi-1 … REQ-pi-5).
- [ ] In a Pi TUI session: `/tob` with no args → picker lists subcommands; pick `env` → output appears as a chat notification (REQ-pi-2).
- [ ] Tab completion: `/tob o` Tab → `omlx` candidates; `/tob omlx st` → `omlx status `; `/tob omlx status --range ` → the six ranges; `/tob image generate --model ` → the seven model names with installed ones marked (REQ-pi-3).
- [ ] `/tob voice speak --voice ` → system voices complete (REQ-pi-3).
- [ ] After installing a rebuilt `tob` that adds a subcommand, `/tob`'s picker and completions include it with no extension change (REQ-pi-2, REQ-pi-3).
- [ ] `/image a cyberpunk cat` → model picker → progress indicator → success notify + saved PNG opens in Preview (REQ-pi-4).
- [ ] `/image -- -40 degree sunset` works (REQ-pi-4).
- [ ] `/voice hello` → voice picker → audio plays; `/voice hello --voice Samantha` skips the picker (REQ-pi-5).
- [ ] `/omlx` in the TUI: overlay opens, range tabs switch data, `c` cycles bar styles, `r` refreshes, wheel scrolls, Esc closes; the 5-s refresh is visible in the header timestamp (REQ-pi-6).
- [ ] `/context` mid-session: bar, percent, used/total/left; right after `/compact`: the "after the next reply" message (REQ-pi-7).

## Gaps

REQ ids with no automated or manual QA coverage yet:

- REQ-pi-2 — no automated test for the bare `/tob` picker; no manual QA flow executed in this session for the picker itself.
- REQ-pi-6 — no automated test for the `/omlx` live overlay; no manual QA flow executed in this session for the overlay interaction.
- REQ-pi-7 — no automated test for the `/context` and `/usage` extensions; no manual QA flow executed in this session for the context bar.
