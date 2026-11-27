# Delta — ci

tracka-leftovers-1: install.sh downloads into a private mktemp directory with
a trap cleanup instead of a fixed /tmp path; the ci.yml header states the
two-phase runner contract in phase-honest wording.

## Modified

### SPEC SECTION Purpose

Make continuous integration and release publishing safe for a public
repository: stranger-authored code never executes on a self-hosted runner,
and release artifacts are verifiable by a stranger. The installer SHALL
download and unpack release assets into a private temporary directory
created with `mktemp -d` and removed by a trap on exit; it SHALL NOT write to
a fixed path under `/tmp` that another local user could predict or pre-empt.
The ci.yml header comment names both REQ-ci-1 phases (pre-switch:
pull_request jobs MAY run self-hosted; post-switch: ephemeral hosted runners,
flip in the same change as the visibility switch) instead of asserting the
post-switch phase alone in the present tense.
