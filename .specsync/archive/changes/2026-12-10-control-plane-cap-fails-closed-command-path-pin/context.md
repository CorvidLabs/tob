# Context

Round-1 review of PR #122 (corvid-agent, 2026-12-10). The fail-open shape was
real: `count` only sums answering sources, so a down hc zeroed the count.
