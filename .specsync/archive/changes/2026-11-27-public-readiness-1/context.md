# Context

An outside review of main (2026-11-27) found the engineering solid but the repo
not ready for strangers. Leif adopted the handoff. This change carries the
code+docs+CI fixes that do NOT need another human decision: license (Leif chose
MIT), HTTPS deps (Leif chose the public-repo exception), portable binary
resolution, project scanning, REQ-ci-1 + workflow hardening (advisor-reviewed by
Astra and Fable), installer checksums, doc drift, README stranger opening
(intent amendment approved). The visibility switch itself is Leif's alone.

Advisor review trail: /tmp/reviews/public-ci-astra.md (Astra, block → all
findings addressed), /tmp/reviews/public-ci-fable.md (Fable, pass; corrections
adopted: fork-PR-supplies-own-workflow enforcement note, SHA pins,
persist-credentials, --clobber dropped, REQ-ci-1 text).
