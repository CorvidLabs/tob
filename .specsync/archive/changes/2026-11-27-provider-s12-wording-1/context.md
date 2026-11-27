# Context

corvid-agent's 6baa588 review of tob#50 found two stale references my §11→§12
renumber missed: the design doc's §12 still said "per §4's precedence" (§4 says
there are no per-field precedence orders) and core.spec.md:68 still cited §11
(now Handoff summary). This change fixes exactly those.
