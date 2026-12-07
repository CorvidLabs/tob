---
change: model-team-benchmark-suite-in-tob-run-every-installed-team-model-qwen4-35b-glm-5-3-flash-qwen3-coder-next-80b-ternary
artifact: testing
---

# Testing

- Pack loader: parses defaults and user packs; refuses malformed front matter
  with an honest error.
- Graders: exact-answer, compile-and-test (fake toolchain command), structural.
- Runner: fake backends prove one-at-a-time ordering, the quiet check, and
  metric extraction; report matrix renders from fake metrics.
- Full swift test green at the change tip; first real report's numbers
  reproduce from committed session JSONLs.
