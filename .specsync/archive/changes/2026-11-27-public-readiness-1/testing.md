# Testing
- swift test: 248/0 (run locally)
- specsync check: 9 specs, 100% file+LOC coverage
- Real-path: TOB_CHOUGH=/nonexistent → plain "chough unavailable" message;
  tob projects --root /tmp/pubready-demo discovers a marker project;
  swift package resolve from clean (no SSH keys involved) over HTTPS
- YAML parse: all three workflows

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-10 | swift test 248/0 (resolver + scan covered by TobCommandTests); real-path: `TOB_CHOUGH=/nonexistent/chough tob doctor` prints the resolved override path in the unavailability message; `tob projects --root /tmp/pubready-demo` discovers the marker project; no /Users/tob or /opt/homebrew literal remains in TobKit path values (rg verified) |
| REQ-ci-1 | workflow YAMLs parse; rg confirms no pull_request_target/workflow_run; all `runs-on` for pull_request jobs are `macos-15` (hosted), release job hosted; every checkout/action pinned to 11bd71901bbe5b1630ceea73d27597364c9af683 (v4.2.2) or CorvidLabs/spec-sync@3d57fa1 with persist-credentials: false; release.yml publishes ${asset}.sha256; install.sh verifies checksum, refuses Intel (bash -n syntax-checked); advisor reviews: /tmp/reviews/public-ci-astra.md (block→addressed), /tmp/reviews/public-ci-fable.md (pass) |
