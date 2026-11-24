---
change: readme-accuracy
artifact: testing
---

# Testing

Prose only: the repo's docs checks (fledge run lint; any docs test that
gates README claims) plus a manual pass that every command the README
names appears in `tob --help` and that no `~~` remains. The change's
own check lane runs at the end.
