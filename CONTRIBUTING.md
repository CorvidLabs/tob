# Contributing to tob

Thanks for looking at tob — a local-first agent toolkit for macOS, written in
Swift 6. Any contribution that lands here has been read by a human and a
machine, and the bar is the same for both.

## Ground rules

1. **Swift first.** tob is Swift 6 with strict concurrency. New tools belong
   in Swift, usually as a `TobKit` type plus a thin `tob` subcommand.
2. **One command per job.** `tob <verb>` does one thing and fails plainly —
   non-zero exit, a plain message, no banner flood.
3. **Never print a secret.** Provider keys are resolved from the environment
   or the Keychain and are never printed, logged, or persisted by tob.
4. **Ceilings are enforced.** No file over 800 lines, no function over
   cyclomatic complexity 15 (`python3 tools/lint_limits.py` — the allowlist
   is empty; CI fails on violations).
5. **Test the real path.** Tests call the command, handler, or default export
   the way it is really called. A green suite that never touches the shipped
   path proves nothing.

## Getting started

```sh
git clone https://github.com/CorvidLabs/tob.git
cd tob
swift build
swift test          # the full suite; most tests run offline
python3 tools/lint_limits.py
```

macOS 15+ and a recent Swift 6 toolchain are required. Tests that talk to a
live oMLX server are tagged and skip when the server is absent.

## The lifecycle (specsync)

tob's behavior is pinned by machine-checkable specs under `specs/`. Substantive
changes go through the [SpecSync](https://github.com/CorvidLabs/spec-sync)
flow: `specsync change new`, answer the scope questions, write the delta for
each affected spec, then let `specsync change check` prove the spec and the
code agree before review. The CI `Archive` gate enforces the lifecycle side of
this — a PR with an open SpecSync change or open Chough session does not build.
The spec-to-code agreement itself is enforced by `specsync check` locally and
in review, not by CI alone, so a reviewer may ask for a delta you thought was
optional.

For doc typos and test-only fixes, skip the lifecycle and just open the PR.

## Pull requests

- One concern per PR; keep the diff readable.
- CI: while the repository is private, CI, chough-labels, and release all run
  on the self-hosted Mac. When the repository goes public, every job moves to
  an ephemeral GitHub-hosted macOS runner (`macos-15` or later), in the same
  change as the visibility switch. Stranger-authored code never
  executes on a self-hosted machine
  (REQ-ci-1), and fork PRs additionally require maintainer approval before
  any workflow runs ("Require approval for all external contributors").
- Reviews are done by both the maintainer and automated reviewers. Automated
  review findings are treated as findings, not verdicts — argue with them if
  they are wrong.
- Squash-merged; the commit message should say what changed and why.

## Reporting bugs and security issues

Bugs: open an issue with the command, what you expected, what happened, and
the output of `tob doctor` if relevant.

Security: do **not** open a public issue — see
[SECURITY.md](SECURITY.md).

## License

MIT — by contributing you agree your work is released under the project's
[MIT license](LICENSE).