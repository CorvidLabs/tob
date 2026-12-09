# `tob onboard`: the stranger-first path to a working seated party

`tob onboard` (REQ-core-43) takes a fresh Apple Silicon Mac with a local model
server to a working seated party in under five minutes. One command: doctor
checks, seats template write, first real quest through the real backend, the
witnessed XP row, the ledger verify — and a printed summary of what was proven.

## Prerequisites

- Apple Silicon Mac, Swift 6, `git`.
- A local oMLX server (or any OpenAI-compatible endpoint the user configures;
  TOB-5: never a silent cloud default).

## What the run does

| Step | Proves | Refusal (R2) |
|---|---|---|
| doctor | oMLX reachable, a model listed, tob binaries found (herdr-core present) | plain named reason; no partial setup |
| seats | the fresh-Mac roster is written — the team roster (`team.toml`) and the seats file generated from it (interactive approval or `--yes`) | approval is required without `--yes` in a non-interactive context; a re-run starts clean; a malformed `team.toml` refuses with a plain message |
| quest | one real quest through the real backend settles done, the witnessed XP row is recorded, the ledger verify is green | a turn that did not settle green refuses with the reason; a ledger that fails the verify refuses loudly |

## Where every artifact lives

- the seats file: the fresh-Mac roster (`[seats.<name>]` tables) generated
  from the team roster and written to the seats config
  (`~/.config/tob/tob.toml`, `TOB_SEATS` override);
- the team roster: `team.toml` in the tob config directory
  (`~/.config/tob/team.toml`, `TOB_CONFIG_HOME` override) — the shipped
  default team (GLM-5.3-Flash orchestrator, Qwen4-35B-A3B general seat,
  Ternary-Bonsai worker). The seats file is generated from this roster: one
  source for both files. The roster is written only when none exists — an
  operator's roster is never overwritten. Seat swaps are edits to this file,
  never code PRs: `tob guide models`, the dashboard roster and `tob onboard`
  all render from it, and a missing file renders the shipped default while a
  malformed row refuses loudly.
- the quest: the first quest driven through the real backend (`--quest <id>` to
  pick one; the default is the first quest);
- the ledger: the evidence ledger events file and its stored head hash
  (`~/.local/share/tob/ledger/events.jsonl`).

## Reading the first XP row

`tob ledger list` prints the rows; `tob ledger verify` re-walks the hash chain
against the stored head. The character panel shows the seat's level and stats
from the roster plus the ledger evidence; a chain that does not verify renders
the panel with an honest unverified marker rather than passing silently.

## Budget

Five minutes. The run prints its elapsed time against the budget at the end of
the flow, with the summary of what was proven and where every artifact lives.
