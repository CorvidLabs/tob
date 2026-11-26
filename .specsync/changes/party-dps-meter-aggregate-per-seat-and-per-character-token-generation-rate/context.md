# Context — party-dps-meter

Leif's party tok/s request, quest q-9-7 (sub q-9-7): `tob agent status` should aggregate token generation rate across the local model team into one party DPS figure, instead of reading each Herdr terminal's tok/s off `hc read` by hand.

What led here: the 2026-11-24 overnight pool observation and the vault note `2026-11-24-omlx-agent-telemetry-and-throughput.md`.

How it was noticed: Leif asked for a party DPS meter; the design was approved by the council in the q-9-7 design round (2026-11-26).

What a resuming session needs to know: the sampler reads omlx usage.models, the agent sampler reads live `hc read` lines into the AgentSample shape, and the aggregation weights seats by active seats.

Constraints: TOB-2 (stable output), TOB-4 (never print a secret), TOB-5 (local only), TOB-6 (plain failures), TOB-9 (tests exercise the real path).
