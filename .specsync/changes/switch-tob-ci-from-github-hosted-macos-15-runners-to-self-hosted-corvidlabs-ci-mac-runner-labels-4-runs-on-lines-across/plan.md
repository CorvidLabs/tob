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
