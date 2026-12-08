---
change: fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
artifact: requirements
---

# Requirements

No requirement text is modified by this change. The four findings are behaviour gaps
against existing requirements:

- **F4 (harness)** — `send`/`wait` turn-handle semantics vs REQ-core harness lines: the
  send must not resend on retry and a turn nobody waited on records `.unobserved`
  (docs/DESIGN-harness-layer.md, F4 paragraph).
- **F11 (party)** — solo-machine independence: distinct weights, queue-not-downgrade,
  named degraded path (docs/DESIGN-party-layer.md, council Fable note).
- **F12 (provider)** — off-argv key storage command and masked-key 401 caution
  (docs/DESIGN-provider-layer.md, F12 residual).
- **F14 (docs/help)** — remaining wording drift from the documented surface (same class
  as the F13 commit).

Each fix keeps the old input/output contract: existing behaviour a reader or writer
depends on still works (TOB-2, TOB-6).
