#!/usr/bin/env python3
"""Runner-policy guard (REQ-ci-1 two-phase), phase-aware and YAML-real.

Replaces the substring greps Grok round-3 MAJOR 1 defeated (quoted block
lists, labels strings, folded scalars, matrix flows, .yaml glob, if:false
decoy jobs, same-line comments). This script parses every workflow file
(.yml AND .yaml) under .github/workflows with PyYAML and inspects the real
job structure:

- Private phase: EVERY job (top-level and reusable-workflow-callers) in
  EVERY workflow MUST run on a self-hosted runner. Any hosted runs-on is a
  violation (paid minutes for nothing).
- Public phase: NO workflow may run any job self-hosted. Hosted-only — the
  allowlist accepts labels that are exact GitHub-hosted names or carry a
  GitHub-hosted prefix (ubuntu-/macos-/windows-). RESIDUAL GAP, inherent to
  label routing: a self-hosted runner labelled inside that prefix space
  (e.g. macos-16-custom) is indistinguishable from a hosted image; the
  prefix match keeps new GitHub images working at the cost of that gap.

A runs-on that cannot be resolved to a concrete label list (matrix
expressions, ${{ }} interpolations, unknown strategy) fails CLOSED: the
guard cannot prove the policy holds, so it refuses. A job that cannot run
at all (`if:` that statically evaluates false) is still checked — the
policy governs what the file SAYS, and a decoy today is a live job after
the next edit.

Usage: runner-policy.py [--phase private|public] [--files <dir>]
Exit 0 = policy holds; exit 1 = violation (names every offending job);
exit 2 = the guard itself could not run (missing PyYAML, unparsable file)
— also a failure for the workflow, surfaced as a plain error.
"""

import argparse
import glob
import os
import sys

try:
    import yaml
except ImportError:
    print("::error title=Runner policy guard::PyYAML is not available — the guard cannot parse workflows and fails closed (install PyYAML on the runner).", file=sys.stderr)
    sys.exit(2)

HOSTED_EXACT = {"ubuntu-latest", "macos-latest", "windows-latest"}
HOSTED_PREFIXES = ("ubuntu-", "macos-", "windows-")


def is_self_hosted_label_list(labels):
    """A resolved runs-on value: list or string. True iff any label is
    'self-hosted' (case-insensitive)."""
    if isinstance(labels, str):
        labels = [labels]
    return any(str(label).strip().lower() == "self-hosted" for label in labels)


def is_unresolvable(value):
    """A runs-on the guard cannot resolve to concrete labels: expressions,
    matrices, non-string/list types. Fails closed."""
    if isinstance(value, str):
        return "${{" in value
    if isinstance(value, list):
        return any(not isinstance(item, str) or "${{" in item for item in value)
    return True  # dicts, None, numbers — not a label list we can judge


def all_hosted(labels):
    """The public phase is an ALLOWLIST (corvid-agent PR-#111 review): a job
    is compliant only when EVERY label is a recognised GitHub-hosted label.
    Anything else — custom labels that route to a self-hosted fleet without
    the literal 'self-hosted' token, empty lists, odd types — is a violation."""
    if isinstance(labels, str):
        labels = [labels]
    if not labels:
        return False
    for label in labels:
        text = str(label).strip().lower()
        if text not in HOSTED_EXACT and not text.startswith(HOSTED_PREFIXES):
            return False
    return True


class NotAMapping(Exception):
    pass


def collect_jobs(doc):
    """Every job in the workflow: top-level jobs plus the jobs of each
    reusable-workflow call's target file is out of scope (the target file is
    itself scanned). Yields (job_name, job_body)."""
    jobs = (doc or {}).get("jobs")
    if jobs is None:
        return
    if not isinstance(jobs, dict):
        # Surfaced via a sentinel violation by evaluate(); collect_jobs is a
        # generator, so report through the caller's channel instead.
        raise NotAMapping("workflow 'jobs' is not a mapping")
    for name, body in jobs.items():
        yield str(name), body or {}


def evaluate(file_path, phase):
    """Return a list of violation strings for one workflow file."""
    violations = []
    try:
        with open(file_path, "r", encoding="utf-8") as handle:
            doc = yaml.safe_load(handle)
    except (yaml.YAMLError, OSError, UnicodeDecodeError) as error:
        print(f"::error title=Runner policy guard::{file_path} cannot be read or parsed ({type(error).__name__}) — the guard fails closed", file=sys.stderr)
        sys.exit(2)

    if not isinstance(doc, dict):
        violations.append(f"{file_path}: workflow is not a mapping ({type(doc).__name__}) — the guard fails closed")
        return violations

    try:
        job_items = list(collect_jobs(doc))
    except NotAMapping as error:
        violations.append(f"{file_path}: {error} — the guard fails closed")
        return violations

    for job_name, body in job_items:
        if not isinstance(body, dict):
            violations.append(f"{file_path}: job '{job_name}' body is not a mapping — the guard fails closed")
            continue
        # A reusable-workflow caller has no runner of its own. A LOCAL call
        # (./path) names a file inside the scanned workflows directory, which
        # this guard scans on its own — safe to skip. A REMOTE call
        # (owner/repo/path@ref) names a file OUTSIDE the scanned tree that
        # this guard can never see, so the caller's real runner is unknown:
        # fail closed in both phases (Grok round-4 MAJOR A — a self-hosted
        # job hid behind a remote callee while the guard exited 0).
        if "uses" in body:
            callee = str(body["uses"])
            if not callee.startswith("./"):
                violations.append(
                    f"{file_path}: job '{job_name}' calls a remote reusable workflow ({callee}) the guard cannot scan — the caller's real runner is unknown; the guard fails closed (REQ-ci-1)"
                )
            continue
        raw = body.get("runs-on")
        if raw is None:
            # GitHub defaults a missing runs-on to ubuntu-latest, so the
            # private phase rejects it; the public phase fails closed too —
            # an unlabeled job is not a provable hosted label set, and the
            # two phases stay symmetric (corvid-agent PR-#111 nit).
            if phase == "private":
                violations.append(
                    f"{file_path}: job '{job_name}' has no runs-on — GitHub defaults it to ubuntu-latest (hosted), which violates the private phase (self-hosted everywhere)"
                )
            else:
                violations.append(
                    f"{file_path}: job '{job_name}' has no runs-on — not a provable GitHub-hosted label set; the guard fails closed (REQ-ci-1 two-phase)"
                )
            continue

        if is_unresolvable(raw):
            violations.append(
                f"{file_path}: job '{job_name}' runs-on is not resolvable to concrete labels ({raw!r}) — the guard fails closed (REQ-ci-1)"
            )
            continue

        selfhosted = is_self_hosted_label_list(raw)

        if phase == "public" and not all_hosted(raw):
            violations.append(
                f"{file_path}: job '{job_name}' runs-on {raw!r} is not a GitHub-hosted label set — at the visibility switch every job must be hosted-only, and custom labels can route to a self-hosted fleet without the literal token (REQ-ci-1 two-phase)"
            )
        if phase == "private" and not selfhosted:
            detail = "GitHub-hosted labels" if all_hosted(raw) else "labels without self-hosted"
            violations.append(
                f"{file_path}: job '{job_name}' runs on {raw!r} ({detail}) while the repository is private — self-hosted everywhere while private (REQ-ci-1 two-phase, Leif 2026-12-09)"
            )
    return violations


def main():
    parser = argparse.ArgumentParser(description="REQ-ci-1 two-phase runner policy guard")
    parser.add_argument("--phase", choices=["private", "public"], required=True)
    parser.add_argument("--files", default=".github/workflows", help="workflows directory")
    args = parser.parse_args()

    patterns = [os.path.join(args.files, "*.yml"), os.path.join(args.files, "*.yaml")]
    files = sorted({path for pattern in patterns for path in glob.glob(pattern)})
    if not files:
        print(f"::error title=Runner policy guard::no workflow files found under {args.files} — the guard fails closed", file=sys.stderr)
        sys.exit(2)

    violations = []
    for path in files:
        violations.extend(evaluate(path, args.phase))

    if violations:
        print("::error title=Runner policy guard::runner policy violations (REQ-ci-1 two-phase):", file=sys.stderr)
        for violation in violations:
            print(f"  - {violation}", file=sys.stderr)
        sys.exit(1)

    print(f"Runner policy holds ({args.phase} phase) across {len(files)} workflow file(s). OK.")
    sys.exit(0)


if __name__ == "__main__":
    main()