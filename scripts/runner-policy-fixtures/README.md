# Runner-policy fixtures

Trees the guard MUST reject (expect exit 1) and shapes it MUST accept
(expect exit 0), replayed by the `Fixture replay` step in the guard job
(corvid-agent PR-#111 review: nothing in CI caught a script regression).
`private-ok`/`public-ok` are the passing shapes; the `b*`/`label-*` trees
are the Grok round-3 bypasses plus corvid-agent's label-only routing shapes.
