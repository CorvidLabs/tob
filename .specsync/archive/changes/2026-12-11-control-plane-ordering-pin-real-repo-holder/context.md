# Context

Round-2 review of PR #122 (corvid-agent, 2026-12-11). The empty-.git probe
checkout silently no-op'd the writer guard, so the ordering claim was
untested; the seeded-holder shape makes the wrong order observable.
