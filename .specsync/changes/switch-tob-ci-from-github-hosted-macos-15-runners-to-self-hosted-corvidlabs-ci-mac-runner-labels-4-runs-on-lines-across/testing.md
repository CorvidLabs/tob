---
change: switch-tob-ci-from-github-hosted-macos-15-runners-to-self-hosted-corvidlabs-ci-mac-runner-labels-4-runs-on-lines-across
artifact: testing
---

# Testing

- grep -rn runs-on .github/workflows/ shows zero macos-15 and four
  self-hosted occurrences with the corvidlabs-ci label.
- git diff limited to the four runs-on lines.
- End-to-end: the next push schedules on the self-hosted runner.
