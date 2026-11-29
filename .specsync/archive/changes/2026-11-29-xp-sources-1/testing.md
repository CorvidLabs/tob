---
change: xp-sources-1
artifact: testing
---

# Testing

Fake-hc drives the real settle paths; ledger assertions read rows back.

## Requirement evidence

| Requirement | Evidence |
|---|---|
| REQ-core-39 | Sources 1+2: settled do-quest pays once (work_item dedup); bare sub-done no-witness records 0 XP unwitnessed; witnessed-then-sub-done pays 40 once; double-done never double-pays (commit a52db6f, suite 338/0). Source 3: self-review records NO row; cross-seat verdict appends the reviewer row (work_item review:<seat>:<artifact>) + review award; ledger errors surface honestly. Source 4: fake gh parses leniently, greens-only pay, non-green/missing-head nil, ci-sync honest n/a without gh, pays once. Panel/ledger list mark unwitnessed rows. |
