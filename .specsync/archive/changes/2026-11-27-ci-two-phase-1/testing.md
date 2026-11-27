# Testing
YAML parse all three workflows (passes); rg: no pull_request_target/workflow_run;
runs-on values match the pre-switch phase; canonical text matches delta after check.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-ci-1 | rg: no pull_request_target/workflow_run in any workflow; runs-on = [self-hosted, macOS] on PR jobs pre-switch, flip instructions present in ci.yml archive job comment + workflow headers; pins = 11bd71901bbe5b1630ceea73d27597364c9af683 + CorvidLabs/spec-sync@3d57fa1; persist-credentials: false on all checkouts; release.yml uploads ${asset}.sha256, install.sh verifies (bash -n); real CI failure tob#51 run 46018167142 motivated the revision (journal entry) |
