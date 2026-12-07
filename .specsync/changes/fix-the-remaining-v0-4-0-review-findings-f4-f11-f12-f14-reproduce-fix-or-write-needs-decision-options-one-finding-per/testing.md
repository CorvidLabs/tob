---
change: fix-the-remaining-v0-4-0-review-findings-f4-f11-f12-f14-reproduce-fix-or-write-needs-decision-options-one-finding-per
artifact: testing
---

# Testing

- Each fix lands with a test that fails without the change and passes with it
  (real-argv for command surfaces, per TOB-9).
- Full `swift test` (386 tests as of base 53f6a6a) green after every commit; the real
  count is restated in each commit message.
- `fledge run fmt` and `fledge run lint` exit 0.
