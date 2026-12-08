---
change: fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
artifact: docs
---

# Docs

- CHANGELOG [Unreleased] gains one entry per fixed finding.
- README matches shipped behaviour for any surface a finding touches.
- A needs-decision finding (if any) gets its options written here, not silently skipped.

## F14 needs-decision (wording drift hunt, 2026-12-07)

F14 fixed the clear wording drift directly (known-panel list now comma-separated;
`tob guide models` no longer launches the retired intern-worker seat;
`tob harness run` / `tob seat show` examples name a current seat). Four drifts
found in the same hunt are judgement calls about what the surface SHOULD be —
the records disagree, so the options are here and nothing was guessed.

### ND-1: the advisor-poll shape — `tob agent party` (docs) vs `tob council party` (binary)

- Documented surface: README.md line 149 and docs/DESIGN-party-layer.md §9.3
  (lines 774, 796, 855, 867) say `tob agent party <party> "<message>"`.
- Shipped surface (since 9c80b1b, agent-safety-2 name-first): the optional
  `seatName` positional on `tob agent` swallows the leading token, so
  `tob agent party <party> "<msg>"` fails with "2 unexpected arguments" and
  `tob agent council party ...` with "3 unexpected arguments". The poll only
  parses as top-level `tob council party <party> "<msg>"` (verified with the
  built binary) or `tob agent <seat> council party <party> "<msg>"`.
- Still naming the dead path: the AgentParty doc comment (Tob.swift ~2645),
  Council.swift's header (line 4) and the user-visible launch task string
  (Council.swift line 284, "launched by tob agent party for seat …").
- Why no test caught it: AgentPartyCouncilTests parses `AgentParty.parseAsRoot`
  directly, never the real CLI shape.
- Options:
  1. **Docs are the surface** — restore `tob agent party <party> "<msg>"`
     (parser work around the seatName positional), keep or drop `tob council
     party` as an alias; comments/hints stay as they are.
  2. **Binary is the surface** — keep `tob council party`; repoint the source
     comments and the launch-task string to `tob council party`, and update
     README + DESIGN-party-layer.md in the docs batch.
  3. **Both** — support `tob agent party` and `tob council party` as the same
     command through one shared implementation.

### ND-2: the dashboard still shows the superseded 2026-11-21 team

- `dashboardTeam` (Sources/TobKit/Dashboard.swift) hardcodes "The three-model
  team (Leif, 2026-11-21)": GLM-5.3-Flash (orchestrator · 2nd review),
  Qwen3.8 27B (checker · reviewer · default), Flint (worker); the attribution
  matching knows GLM/Qwen/Flint model names only.
- Current team (Leif 2026-12-06/07; `tob guide models`, the house rules):
  GLM orchestrator/planner/second-reviewer, Qwen4 general/reviewer/checker,
  Bonsai intern coding/review. Qwen3.8 and Flint are retired — the live page
  shows a team that no longer exists.
- Why it is not a pure prose fix: updating the roster means touching the model
  matching (which live oMLX models attribute to which member) — behaviour, not
  wording — and the dashboard's bakeoff inputs (recall/scorecard files) are
  from the old team's measurement runs.
- Options:
  1. Update `dashboardTeam` to the 2026-12-07 seats and extend the matching
     (Qwen4-35B-A3B-oQ6e-mtp, Ternary-Bonsai-2.5-27B-mlx-2bit) as a tested
     behaviour slice.
  2. Defer the dashboard team to the dashboard/docs batch; F14 stays help/hint
     wording only.
  3. Derive the dashboard team from the seats config / `orchestraSummary`
     instead of a hardcoded list (larger redesign; kills the drift class).

### ND-3: docs/MODELS.md still documents the 2026-11-21 team

- MODELS.md §1/§3/§4/§8 list flint-oQ4e, Qwen3.8-27B and the flint-worker /
  qwen38-* templates as seated, and claim "`tob guide models` prints the same
  seats" — no longer true (the guide prints the 2026-12-06 seats; 67a0833 and
  53f6a6a moved the code, the doc was not updated).
- Options:
  1. Update MODELS.md's seat/tool/template sections to the 2026-12-07 seats in
     the docs batch (with CHANGELOG + README).
  2. Treat MODELS.md as a dated research record (its front matter says
     2026-11-21) and add a header note pointing at `tob guide models` / the
     house rules as the current truth, leaving the measured tables intact.

### ND-4 (minor): roster display names vs the ids the surface accepts

- `tob agent` renders roster rows with uppercased names (e.g. "GLM53"), but
  `tob agent <name> status` and `--panel <name>` match the lowercase seat ids
  case-sensitively: `tob agent GLM53 status` refuses with "unknown character
  panel: GLM53" (the fixed error now lists the lowercase ids, so recovery is
  one step). The help says "<seat-name> The agent seat/character name" without
  saying which form.
- Options: (1) match case-insensitively (behaviour change, small); (2) render
  the id itself in roster rows (wording change); (3) leave as is and document
  the id form in the help text.
