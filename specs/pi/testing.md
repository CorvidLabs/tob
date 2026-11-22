---
spec: pi.spec.md
---

# Pi — testing

## Automated Testing

The automated suite is `pi-extensions/tob.test.ts`, run with
**`fledge run test-pi`** (command: `node --test pi-extensions/tob.test.ts`). It runs
under Node's built-in test runner with a **fixture dump-help tree and a fake `pi`
host** — no live `tob` binary, no Pi runtime. It covers `tob.ts` only;
`omlx-status.ts` and `context-usage.ts` have no automated tests today.

| Test group (in `pi-extensions/tob.test.ts`) | Type | What It Covers |
|--------------------------------------------|------|----------------|
| `splitArgs turns an argument string into argv tokens` | node:test | Basic tokenization, empty/whitespace input (REQ-pi-1). |
| `splitArgs honors double and single quotes` | node:test | Quoted groups, mixed quoted/unquoted (REQ-pi-1). |
| `splitArgs forwards the end-of-options marker` | node:test | `--` survives splitting (REQ-pi-1). |
| `completing `im` replaces the whole argument text with `image `` | node:test | Full-replacement completion value with trailing space (REQ-pi-3). |
| `completing `omlx st` … `omlx status `` | node:test | Walking into subcommands on partial names (REQ-pi-3). |
| `completing a model option value keeps the option and command in the value` | node:test | Option-value completion via the `optionValues` resolver, full-line values (REQ-pi-3). |
| `completing `im generate` keeps walking into the subcommand` | node:test | Partial subcommand + sub-position completions (REQ-pi-3). |
| `completing `image ` offers subcommands with a trailing space` | node:test | Subcommand listing at a node (REQ-pi-3). |
| `completing `omlx status --range 7d --j` completes the flag` | node:test | Flag name completion with a consumed option value behind (REQ-pi-3). |
| `completing `image generate --model sd` completes through optionValues` | node:test | Value prefix filtering through the resolver (REQ-pi-3). |
| `completing `image generate --model=sd` completes the value part` | node:test | `--opt=value` form (REQ-pi-3). |
| `completing `image generate a cat --model sd` … after positionals` | node:test | Options after positional arguments (REQ-pi-3). |
| `completing `image generate "a cat" --o` completes the out value` | node:test | Short-option completion after a quoted positional; value keeps the quotes (REQ-pi-3). |
| `completing `image generate --m` suggests the long option, not the short value` | node:test | `--x` matches long names only (REQ-pi-3). |
| `completing after `--` suggests no options or values` (×2) | node:test | End-of-options suppression for option names and values (REQ-pi-3). |
| `completing never suggests `--version` or `--help`` | node:test | Bookkeeping flags filtered from suggestions (REQ-pi-3). |
| `parseImageModels reads the list-models JSON` | node:test | `--json` envelope parsing, dedupe, empty/garbage → [] (REQ-pi-4). |
| `parseImageArgs handles --model, --out, --, and unknown options` | node:test | Space/`=` forms, `--`, unknown-option error text (REQ-pi-4). |
| `parseImageArgs errors when an option has no value` | node:test | Missing-value and dash-value errors (REQ-pi-4). |
| `parseVoiceArgs handles --voice, --, and unknown options` | node:test | Voice option forms, `--`, unknown-option error (REQ-pi-5). |
| `parseVoiceArgs errors when an option has no value` | node:test | Voice missing-value errors (REQ-pi-5). |
| `parseVoiceNames reads the voice list from list-voices output` | node:test | `say -v ?` line parsing, dedupe, empty input (REQ-pi-5). |
| `CompletionItem carries the full replacement value` | node:test | Item shape contract for `applyCompletion` (REQ-pi-3). |
| `` `/image a cat` picks a model from the canned list and execs generate with `--` before the prompt`` | node:test (fake pi) | List call, picker, exact `image generate --model … -- <prompt>` argv (REQ-pi-4). |
| `` `/image a cat --out /tmp/x --model sdxl` carries `--out` into the generate argv`` | node:test (fake pi) | Full argv order: `--model`, `--out`, `--`, prompt (REQ-pi-4). |
| `` `/voice hello --voice Daniel` skips list-voices and execs speak`` | node:test (fake pi) | No list call; exact speak argv (REQ-pi-5). |
| `` `/voice hello` uses the voice picker`` | node:test (fake pi) | List call then speak with picked voice (REQ-pi-5). |
| `` `/image -- -40 degree sunset` forwards `--` before the prompt`` | node:test (fake pi) | Dash-starting prompt stays intact (REQ-pi-4). |
| `` `/tob` retries the help dump when the first dump fails`` | node:test (fake pi) | Failed dump not cached; second completion succeeds (REQ-pi-3). |

## Manual Testing

- [ ] `fledge run test-pi` passes after `fledge run install` (the installed copy is what
  runs, but the tests run against the repo copy) (all of REQ-pi-1…5).
- [ ] In a Pi TUI session: `/tob` with no args → picker lists the current subcommands;
  pick `env` → output appears as a chat notification (REQ-pi-1, REQ-pi-2).
- [ ] Tab completion: type `/tob o`, Tab → `omlx` candidates; `/tob omlx st` →
  `omlx status `; `/tob omlx status --range ` → the six ranges; `/tob image generate
  --model ` → the seven model names with installed ones marked (REQ-pi-3).
- [ ] `/tob voice speak --voice ` → system voices complete (REQ-pi-3).
- [ ] After installing a rebuilt `tob` that adds a subcommand, `/tob`'s picker and
  completions include it with no extension change (REQ-pi-2, REQ-pi-3).
- [ ] `/image a cyberpunk cat` → model picker → progress indicator → success notify +
  the saved PNG opens in Preview (REQ-pi-4).
- [ ] `/image -- -40 degree sunset` works (REQ-pi-4).
- [ ] `/voice hello` → voice picker → audio plays; `/voice hello --voice Samantha` skips
  the picker (REQ-pi-5).
- [ ] `/omlx` in the TUI: overlay opens, range tabs switch data, `c` cycles bar styles,
  `r` refreshes, wheel scrolls, Esc closes; the 5-s refresh is visible in the header
  timestamp (REQ-pi-6).
- [ ] `/omlx 7d` opens directly on the 7-day range; `/omlx rainbow` switches style;
  `/omlx bogus` warns with the usage line (REQ-pi-6).
- [ ] `/omlx` outside the TUI (e.g. non-interactive run) prints the plain
  `tob omlx status --range today` report (REQ-pi-6).
- [ ] `/omlx` shows the in-Pi context windows for the team models per
  `~/.pi/agent/models.json`; no key material anywhere in the overlay (TOB-4).
- [ ] `/context` mid-session: bar, percent, used/total/left; right after `/compact`:
  the "after the next reply" message (REQ-pi-7).
- [ ] oMLX server down: `/omlx` body shows the fetch error line; `/tob omlx status`
  shows the unreachable message + `[exit 1]` (REQ-pi-6, REQ-pi-1).

## Edge Cases & Boundary Conditions

| Scenario | Expected Behavior |
|----------|-------------------|
| `tob` binary missing at `~/.local/bin/tob` | Commands notify the exec failure + exit code; no crash of the Pi process. |
| Help dump times out (30 s) or returns garbage | `null` tree → no completions; the next completion retries the dump. |
| Ambiguous subcommand prefix (two subcommands match) | No completion offered (null), not a wrong guess. |
| Option value starting with `-` (e.g. `/image x --model -m`) | `needs a value` error, nothing exec'd (pinned). |
| Unknown option to `/image` / `/voice` | Error notify naming the offending option; no exec. |
| Prompt with quotes and spaces | Quote-aware split keeps it one token; `--` guard on the exec. |
| `list-models` fails (tob error) | Model picker gets an empty list → `/image` picker has no options (cancellable). |
| Voice list empty (`say -v ?` output unparseable) | `/voice` without `--voice` notifies "No voices found". |
| `~/.pi/agent/models.json` missing or malformed | In-Pi context column shows `-` for all models. |
| oMLX usage stats disabled on the server | Overlay shows "Usage stats are off on the server." instead of the usage table. |
| SSD cache over its cap | Error line "Over its cap by N GiB. The cap is not being enforced." |
| Very long `/tob` command (model generation) | 10-min (or 20-min for `/image`) timeout kills the run; working indicator clears in `finally`. |
