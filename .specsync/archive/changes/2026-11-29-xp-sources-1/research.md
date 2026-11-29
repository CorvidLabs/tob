---
change: xp-sources-1
artifact: research
---

# Research

- gh CLI is installed and authenticated as 0xLeif (keyring) — verified live
  (`gh auth status`). `gh run list --json` and `gh api` need no new token;
  tob shells out and never prints token material.
- The unfreeze demo passed before this change was opened (send exit 0 settled;
  poll 1 verdict + honest timeout), so the settle paths that sources 1-3 hook
  into are proven on the real machine.
- hc settle-turn numbering: a fresh session's first send can report the banner
  turn (0) while the settle lands on the next turn — wait now re-observes the
  advanced turn (fix pushed on this branch).
