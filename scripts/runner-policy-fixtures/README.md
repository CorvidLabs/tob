# Runner-policy fixtures

Trees the guard MUST reject (expect exit 1) and shapes it MUST accept
(expect exit 0), replayed by the `Fixture replay` step in the guard job
(corvid-agent PR-#111 review: nothing in CI caught a script regression).
`private-ok`/`public-ok` are the passing shapes; the `b*`/`label-*` trees
are the Grok round-3 bypasses plus corvid-agent's label-only routing shapes.

Post-review hardening (corvid-agent PR-#111 review + Bonsai dogfood review):
the replay step fails closed if this directory is missing or has fewer than
two fixtures (a zero-iteration loop must not pass); the public-phase
allowlist's residual prefix gap (a self-hosted runner labelled inside the
ubuntu-/macos-/windows- prefix space) is documented in the script docstring
and is inherent to label routing.
Grok round-4 additions: remote-uses-public fails closed (a remote reusable
callee is outside the scanned tree, so the caller's real runner is unknown);
local-uses-ok passes the private phase (a ./ callee is inside the tree and
scanned on its own) and is rejected in the public phase (the callee is
self-hosted).
