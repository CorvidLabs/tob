# Requirements

REQ-ci-1 SHALL state the two-phase runner contract as recorded in
specs/ci/requirements.md (pre-switch self-hosted allowed for pull_request with
embedded flip instructions; post-switch hosted for every pull_request job and
the release job, flip landing with the visibility switch). Checksum, SHA-pin,
no-pull_request_target/workflow_run, and persist-credentials clauses hold in
both phases.
