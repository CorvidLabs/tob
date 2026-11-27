# Context

Fable r7 (2026-11-27) reviewed the provider design and found main's council-approved
doc (#36) already covers her blocker (generic /models probe) and the security must
(omlx-only default scoping — on main generalized to origin-bound refs per council).
The only r7 item main lacked is the concrete first-implementation-slice scope.
This change adds §11 with that scope and touches nothing else. PR #48 was closed
in favor of this delta (corvid-agent correctly blocked #48 for rolling back the
approved doc).
