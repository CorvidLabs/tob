---
hi: 1
families: [TOB]
---

# tob

## Intent

I want "the agent tool for this Mac": one Swift CLI that I and the local agents use for everything on this Mac, including the models, the agents, the vault, images, voice and status.

Source: Leif in a Claude Code session, 2026-11-21, choosing "The agent tool for this Mac" for what tob is; then, for who it must serve, "You in a terminal", "Local agents via shell" and "You inside Pi"; for what must never break, "Never print a secret", "Local only" and "Failures are loud"; and for how it is built, "Swift first", "One command each" and "Tested real paths". Not chosen as tob-wide criteria: other people's Macs, and agents staying out of `people/` and pinned `git@` dependencies, which he chose to keep as rules of the vault and package contracts. Leif approved the nine criteria below as written ("Approve as written") on 2026-11-21.

## Criteria

- **TOB-1**  In a terminal, every tob command gives me clear help and output I can read at a glance.
- **TOB-2**  A local agent that runs tob from a shell gets stable output, never an interactive prompt, and a non-zero exit when something fails.
- **TOB-3**  Inside Pi I can reach tob through `/tob`, with Tab completion generated from tob's own help, and through `/image` and `/voice` with pickers.
- **TOB-4**  tob never prints a secret: API keys, the oMLX `secret_key` and tokens never reach its output, its logs or the files it writes.
- **TOB-5**  tob runs locally first: the default and every default-configured seat is a local model, and no data leaves the machine by default. Cloud model endpoints are allowed only as explicitly configured per-seat provider profiles (never a silent default), and no data goes to an outside service beyond the endpoint a seat is explicitly bound to. (Amended 2026-11-24 by Leif, recorded from his words "Amend TOB-5" answering the TOB-5 conflict raised by the design council — the original 2026-11-21 wording was "tob runs locally: it never uses a cloud model and never sends my data to an outside service.")
- **TOB-6**  Every failure exits non-zero with a plain message that says what to do next; nothing fails silently.
- **TOB-7**  tob is written Swift first: Swift, then Rust, then shell glue, and Python or TypeScript only where the ecosystem requires it, such as diffusers or Pi extensions.
- **TOB-8**  Each job is one tob command, such as `tob vault` or `tob image 3d`, not a separate script.
- **TOB-9**  tob's tests exercise the real behaviour, such as the command handlers and the real search backend, not only pure helpers.
- **TOB-10**  Agent characters earn XP for correct tob usage: a tob command that writes pays the character named by --as <seat> (or TOB_AS), never a read, never an unnamed human; one award per (seat, verb, target); no daily cap by default (Leif, 2026-12-11: "unlock it... why would we lock it at a certain amount to discourage its use?"); an operator may set one in xp.toml, beyond which usage records honestly unpaid.
- **TOB-11**  tob should be the daemon and then it drive all of it
- **TOB-12**  tob shows me which agents are working and lets me cap how many may work at once
- **TOB-13**  tob keeps a queue of work that I add to with one command and the daemon runs
- **TOB-14**  the agents do quests and talk and work with their party through tob
- **TOB-15**  TOB first always: tob talks to agents through its own verbs — the raw herdr passthrough command is removed from tob entirely, never a fallback.
- **TOB-16**  The dashboard is the party's mission control: quests, party, characters, and what tob's commands see are readable from one page — the bakeoff-era sections step back.
- **TOB-17**  The orchestrator never idles: while a worker runs it fans out, dispatches the next quest, or works the records — no sleep beyond about fifteen seconds; polling is a glance, not a wait.
- **TOB-18**  Tob's terminal output should look like the quest board: tree-shaped, status-glyphed, scannable at a glance — the way the orchestrator renders tob quest list in chat is the bar for tob's own UI.
- **TOB-19**  tob is a CLI first: the experience (guide, onboard, the chough-first workflow) ships in the binary and works on a machine that only installed tob, and tob tells the user when a newer release exists and can update itself.
- **TOB-20**  The morning sweep turns recorded failure into standing instruction: open process bugs and the week's learned journal posts appear as a 'process lessons in force' block in the morning facts, read by every agent that day.
- **TOB-21**  tob builds and its tests run on Linux. Features that need macOS, such as speaking aloud and the launchd agents, stay on macOS and say so; everything else runs.
- **TOB-22**  Inside Pi there is exactly one /context command: the installed pi-context-view extension; the hand-written context-usage.ts duplicate is removed from the repo and from the install task (Leif, pi chat 2026-12-12).
- **TOB-23**  tob's CLI commands run at their floor on this machine: no avoidable subprocess, network, or framework-startup cost in representative invocations; the four-command latency suite (help, guide models, vault path, omlx status --json) measures 47.8ms sum-of-mins, down from 861ms (-94.4%), with behavior byte-identical
## Source 2026-12-09 — control plane (Leif, pi chat)

On 2026-12-09, Leif in this pi chat said: "i wanna use and know tob is helping a ton and working well.. and see the agents use tob. level up. do quests, talk and work with their party.. and have tob manage the number of live agents working and the queue of work and daeme and all". TOB-12, TOB-13 and TOB-14 are plain-sentence captures of that statement (paraphrase by the agent, not Leif's words; the exact wording is above). He chose the control plane (live agents + work queue + daemon) as the first change for it.

## Source 2026-12-11 — the CLI is the whole product; self-update awareness (Leif, pi chat)

On 2026-12-11, Leif in this pi chat said: "But they're not gonna have the repo. They're only gonna have the CLI, the TOB CLI — they'll just like install it and then they'll just have the CLI there. And they'll… we'll need a TOB update and, you know, to see the latest version and like to, you know, auto update and stuff like that." TOB-19 is a plain-sentence capture of that statement (paraphrase by the agent, not Leif's words; the exact wording is above). Build shape (tob update with SHA-256 verify, cached never-blocking update hint, guide/onboard carrying the session-first rule) is quest q-19, not criteria. First captured 2026-12-11 inside chough session 2026-12-12-tob19-cli-selfupdate; the capture was orphaned by an orchestrator checkout reset (bug 2026-12-12-silent-push-failure family) and re-added under the same permanent ID on 2026-12-12.

## Source 2026-12-12 — the orchestrator never idles (Leif, pi chat)

On 2026-12-12, Leif in this pi chat said: "I want to make sure that you as an orchestrator, you're you're not ever running sleep for more than like a very short amount, like 15 seconds or something like that. I would much rather you have a small subagent uh to deal with it or do it or anything like that or you fan out or you just, you know, do something else where you can stay and continue working on stuff like maybe you should be working on a um a Tob side quest or something or you should be having an agent work on that and managing that or something like that. I just don't like when you're sleeping for 200 for 90 seconds." TOB-17 is a plain-sentence capture of that statement (paraphrase by the agent, not Leif's words; the exact wording is above).

## Source 2026-12-12 — the quest board is the bar for tob's UI (Leif, pi chat)

"That this is what I want for Tob. I really would like this kind of experience and this kind of terminal UI experience and that stuff because this is this looks amazing. So that is the stuff that I want to add to Tob." — said about the orchestrator's hand-rendered quest board (tree characters, status glyphs, worker/status per line, rebuilt fresh from `tob quest list` each reply). TOB-18 is a plain-sentence capture (paraphrase by the agent, not Leif's words; the exact wording is above). Scope: tob's own commands — quest list, agent status, agents view — render in that shape natively; the dashboard quests card (q-16-1) is the same rendering in HTML.

## Source 2026-12-12 — morning lessons (Leif, pi chat)

Leif, 2026-12-12, asked for compounding knowledge in tob ("do we have any mechanism to compound knowledge and learn through tob?") and approved the morning-lessons fix with "Yes, I want you to do that." TOB-20 is a plain-sentence capture (paraphrase by the agent, not Leif's words; the ask and approval are in pi chat session 01a26571, lines ~1180-1230). Captured inside chough session 2026-12-12-tob20-morning-lessons (house rule 5).

## Source 2026-12-11 — Linux (Leif, this chat)

On 2026-12-11, Leif in this chat said: "I need all of the unit tests and all the tests and the entire thing, well not the entirety, because some features will need uh Mac OS or whatever, but I need it all to run on Linux and be able to run on Linux." TOB-21 is a plain-sentence capture of that statement (paraphrase by the agent, not Leif's words; the exact wording is above). Main had already used TOB-19 for the CLI.

## Source 2026-12-11 — dashboard mission control (Leif, pi chat)

On 2026-12-11, Leif in this pi chat said: "if we could update the dashboard a lot, I think a lot of it's kind of outdated. If we could just maybe switch it more to like the quests and party and character and and stuff like that and lean into just all the command, like being readable from there, that'd be great." TOB-16 is a plain-sentence capture of that statement (paraphrase by the agent, not Leif's words; the exact wording is above). Build-out is phased: q-13-4 (party card) in flight; then quests card, then the page restructure.

## Source 2026-12-11 — TOB-first, no raw passthrough (Leif, pi chat)

On 2026-12-11, Leif in this pi chat said: "I'm noting that you're still using TOB space HC for the commands, where I think we should just remove that command entirely from Tob, and we should just uh always just use Tob to talk to the agents and and that stuff. Like it should just be Tob first always and that should help drive and and everything." TOB-15 is a plain-sentence capture of that statement (paraphrase by the agent, not Leif's words; the exact wording is above).

## Amendment 2026-11-27 — tob serves other people's Macs too (Leif, pi chat t14z)

The 2026-11-21 decision excluded "other people's Macs" from tob's criteria. On
2026-11-27, in the morning interview (structured selection "Amend intent (Recommended)"
on the public-readiness handoff), Leif amended that: tob is FOR other people's Macs
too — that is the point of making the repository public. The README speaks to a
stranger; the criteria below keep their meaning (never print a secret, local only,
failures are loud, Swift first, one command each, tested real paths), now applied to
anyone's Mac. Source: Leif, pi chat t14z, 2026-11-27 morning interview.

## Source 2026-12-12 — CLI latency at the floor (autoresearch arc, Leif's decisions)

The latency objective came from Leif's autoresearch mission for the tob CLI (the
session's .auto/prompt.md objective: reduce end-to-end wall time of representative tob
invocations on this machine, against the local oMLX server). The arc converged at 47.8ms
suite_ms (sum of per-command mins, RUNS=31), down from an 861ms first baseline (-94.4%),
with byte-identical behavior and the full suite green; it was committed directly in the
autoresearch worktree with no Chough/SpecSync change-gating. On 2026-12-12, in this pi
chat, Leif decided: "Bring through Chough" (the committed arc must gain a Chough session
and a SpecSync change with deltas before it is treated as final product) and "Neither —
close it" (the dep-pin rule stays and the omlx keychain ACL is unchanged; the two
remaining measured levers — the ~11ms dyld-framework tax and the ~10ms `security`
subprocess wall — are deferred, not authorized). TOB-23 is a plain-sentence capture of
the mission's outcome (paraphrase by the agent; Leif's exact decisions are quoted above).
Captured inside chough session 2026-12-12-cli-latency (house rule 5).
