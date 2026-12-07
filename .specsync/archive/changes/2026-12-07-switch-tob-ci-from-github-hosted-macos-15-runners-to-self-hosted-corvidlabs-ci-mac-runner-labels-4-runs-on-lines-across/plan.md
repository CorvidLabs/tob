---
change: switch-tob-ci-from-github-hosted-macos-15-runners-to-self-hosted-corvidlabs-ci-mac-runner-labels-4-runs-on-lines-across
artifact: plan
---

# Plan

## Approach

One ops edit: flip the four runs-on lines so CI jobs land on the CorvidLabs
CI Mac self-hosted runner instead of burning hosted minutes. Verified by grep;
CI green on the next push is the end-to-end proof.

## Out of scope

Runner installation and registration (done on the CI Mac by Leif); any other
workflow content (triggers, steps, matrices, concurrency groups).

## Steps

1. Edit the four lines; grep verify; commit.

## Risks

- If the runner is not yet registered or labeled corvidlabs-ci, jobs queue
  until it is: the label is chosen to match the runner Leif will register.

## Constraints consulted

- Leif's direction in pi chat (switch to self-hosted; "make qwen do it NOW").
- TOB-2/TOB-8: drive through tob's own harness seam; TOB-4: no secrets in
  workflow files or records.
- The worker correctly refused to edit under the ticket-B session; this
  dedicated change is the process fix.
