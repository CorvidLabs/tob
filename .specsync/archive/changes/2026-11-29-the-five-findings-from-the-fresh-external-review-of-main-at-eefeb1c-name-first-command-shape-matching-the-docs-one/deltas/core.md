---
change: the-five-findings-from-the-fresh-external-review-of-main-at-eefeb1c-name-first-command-shape-matching-the-docs-one
module: core
---

# Deltas — core

## Modified

### REQUIREMENT REQ-core-36

Agent driving SHALL be scoped, honest and name-first. (1) The command shape is
name-first: `tob agent <name> status|send|stop|do quest`; the verb-first forms
SHALL be refused with a usage line naming the documented shape, and the README
and help SHALL show one shape only. (2) The advisor poll SHALL resolve a seat's
live session through one lookup that matches only the tob-owned spawn name
(`tob-<seat>`); a hand-launched terminal whose template collides SHALL never be
adopted, and a seat without its tob-owned session SHALL be spawned, never
hijacked. (3) A poll verdict SHALL be the reply to the convening turn, never
the first line of the whole transcript; a session whose reply turn cannot be
identified SHALL honestly report no verdict. (4) On a fresh machine the roster
SHALL resolve first: `tob agent status` SHALL print the roster and exit 0 with
no default scorecard and no ledger, a missing default scorecard being an empty
state. (5) The panel SHALL verify the ledger the same way `tob ledger verify`
does and show an honest verified/unverified marker; the docs SHALL describe the
head file as a tripwire beside the ledger, not an anchor an agent cannot
rewrite.

Acceptance Criteria:
- A test invokes each name-first form; verb-first is refused with a usage line.
- A hand-launched template-named terminal is not adopted (test); spawn-if-needed never hijacks.
- A transcript whose first line is not the verdict still yields the right verdict (test).
- On an isolated empty HOME, `tob agent status` exits 0 printing the roster (test).
- The panel's marker matches `tob ledger verify`'s result (test).
