---
change: ci-runner-flip-to-self-hosted-ci-yml-and-chough-labels-yml-runs-on-lines-move-to-self-hosted-macos-arm64-now-that-the
artifact: context
---

# Context

CorvidLabs ran out of GitHub-hosted Actions minutes (Leif, 2026-12-06: switch
to self-hosted, then "make qwen do it NOW"). Leif registered five idle
corvid-mac runners at the org level. The first PR attempt (#103) bundled the
workflow flip with template renames and used a no-spec change - the corvid-agent
review correctly rejected it: REQ-ci-1 (self-hosted forbidden) was broken, the
release workflow's trojanized-tag comment contradicted the flip, and template
references dangled. This change is the process-correct redo: flip ci +
chough-labels only, keep release hosted, amend REQ-ci-1 to its two-phase form,
fix the docs. The template rename rework stays on party-harness-driving as its
own change.
