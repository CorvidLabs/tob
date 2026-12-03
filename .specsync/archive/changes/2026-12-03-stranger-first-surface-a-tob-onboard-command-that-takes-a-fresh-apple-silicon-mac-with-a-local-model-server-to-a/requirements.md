---
change: stranger-first-surface-a-tob-onboard-command-that-takes-a-fresh-apple-silicon-mac-with-a-local-model-server-to-a
artifact: requirements
---

# Requirements

R1 (`tob onboard`, one command): Tob SHALL provide `tob onboard` that takes a
fresh Apple Silicon Mac with a local model server (oMLX first; any
OpenAI-compatible endpoint the user configures second — TOB-5: never a silent
cloud default) to a working seated party in under five minutes: doctor checks
(server reachable, a model listed, tob binaries found), a seats config written
(user-approved interactively or `--yes` with defaults), one real quest driven
through the real backend, the first witnessed XP row recorded in the ledger,
and `tob ledger verify` passing — ending with a printed summary of what was
proven and where every artifact lives.

R2 (honest refusal, no partial setup): every onboard step that cannot be
completed SHALL stop the onboard with a plain named reason (TOB-6) — server
unreachable, no models, user declined the seats write — leaving no half-written
config; a re-run starts clean.

R3 (generated command surface): help text, usage strings, error hints and the
README command table SHALL derive from the same source as the registered
ArgumentParser command definitions, so the documented surface cannot drift
from behavior (the drift class that produced review findings F3/F12/F13); a
test SHALL assert the rendered help tree matches the registered surface, and
golden panels regenerated from the same source stay byte-stable.

R4 (stranger-test acceptance): the onboard path SHALL pass the stranger test's
first slice — a fresh agent, a clean account, one command to a verified seated
party — as Leif's 9/10 plan items 5 and 8 require.

Satisfies TOB-1 (readable help/output), TOB-2 (stable non-interactive output),
TOB-5 (local first, no silent cloud), TOB-6 (plain failures).
