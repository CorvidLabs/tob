---
kind: session
id: 2026-12-12-remove-context-usage-extension
aliases: [remove-context-usage-extension]
objective: "Remove the duplicate /context extension: delete pi-extensions/context-usage.ts and stop copying it in fledge.toml's install task, so pi-context-view is the single /context provider (Leif, pi chat 2026-12-12)"
stage: done
stage_status: archived
iteration: 1
native_change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
criteria: [TOB-22]
observations: [2026-12-12-remove-context-usage-verified]
closed: 2026-12-12
outcome: done
---
# Remove the duplicate /context extension: delete pi-extensions/context-usage.ts and stop copying it in fledge.toml's install task, so pi-context-view is the single /context provider (Leif, pi chat 2026-12-12)

## Goal

Remove the duplicate /context extension: delete pi-extensions/context-usage.ts and stop copying it in fledge.toml's install task, so pi-context-view is the single /context provider (Leif, pi chat 2026-12-12)

## Where it stands

## Decisions and why

## What was verified

- The duplicate /context extension is gone and nothing regressed: pi-extensions/ holds only omlx-status.ts, tob.test.ts, tob.ts (context-usage.ts deleted); fledge.toml's install task and specs/pi name no context-usage.ts or REQ-pi-7; specsync check --spec pi passed; fledge run test-pi green (fail 0, 2.1s); the installed duplicate in the user Pi extensions directory was removed earlier the same day, leaving pi-context-view as the single /context provider. ^2026-12-12-remove-context-usage-verified

## Bugs

None.

## Open threads

## Timeline

- 2026-12-12T16:51:25Z · start · intent → intent · Remove the duplicate /context extension: delete pi-extensions/context-usage.ts and stop copying it in fledge.toml's install task, so pi-context-view is the single /context provider (Leif, pi chat 2026-12-12) ^t-701d5b
  - revision: d6f561e6a96036c9756bfc71e70c0f2b636e9994
  - by: unknown agent (hc t1vd)
- 2026-12-12T17:16:33Z · direct-native-write · intent → intent · remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s's lifecycle records changed outside Chough: verification-attempts.json changed; state stays implementing ^t-50313d
  - native_change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
  - revision: 85add551c45a65b3f624db6c974082ae608498cb
  - direct_write:
    - change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
    - files:
      - verification-attempts.json: changed
    - before_state: implementing
    - after_state: implementing
  - by: unknown agent (hc t1vd)
- 2026-12-12T17:16:33Z · direct-native-write · intent → intent · remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s's lifecycle records changed outside Chough: verification-attempts.json changed; state stays implementing ^t-3777b3
  - native_change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
  - revision: 85add551c45a65b3f624db6c974082ae608498cb
  - direct_write:
    - change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
    - files:
      - verification-attempts.json: changed
    - before_state: implementing
    - after_state: implementing
  - by: unknown agent (hc t1vd)
- 2026-12-12T17:16:33Z · direct-native-write · intent → intent · remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s's lifecycle records changed outside Chough: state.json changed, approvals.json changed; state verifying → draft ^t-f9fcf5
  - native_change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
  - revision: 85add551c45a65b3f624db6c974082ae608498cb
  - direct_write:
    - change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
    - files:
      - state.json: changed
      - approvals.json: changed
    - before_state: verifying
    - after_state: draft
  - by: unknown agent (hc t1vd)
- 2026-12-12T17:16:33Z · direct-native-write · intent → intent · remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s's lifecycle records changed outside Chough: state.json changed, review.json added, review-attempts.json added; state stays verifying ^t-fff52e
  - native_change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
  - revision: 85add551c45a65b3f624db6c974082ae608498cb
  - direct_write:
    - change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
    - files:
      - state.json: changed
      - review.json: added
      - review-attempts.json: added
    - before_state: verifying
    - after_state: verifying
  - by: unknown agent (hc t1vd)
- 2026-12-12T17:16:33Z · advance · intent → design ·  ^t-aad723
  - native_change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
  - revision: 85add551c45a65b3f624db6c974082ae608498cb
  - by: unknown agent (hc t1vd)
- 2026-12-12T17:16:33Z · advance · design → plan ·  ^t-bf3fe3
  - native_change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
  - revision: 85add551c45a65b3f624db6c974082ae608498cb
  - by: unknown agent (hc t1vd)
- 2026-12-12T17:16:33Z · advance · plan → build · native:verifying ^t-500ae9
  - native_change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
  - gate: native:verifying
  - revision: 85add551c45a65b3f624db6c974082ae608498cb
  - by: unknown agent (hc t1vd)
- 2026-12-12T17:16:33Z · advance · build → test · native:verifying ^t-e1afee
  - native_change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
  - gate: native:verifying
  - revision: 85add551c45a65b3f624db6c974082ae608498cb
  - by: unknown agent (hc t1vd)
- 2026-12-12T17:16:33Z · advance · test → accept · native:verifying ^t-8220ae
  - native_change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
  - gate: native:verifying
  - revision: 85add551c45a65b3f624db6c974082ae608498cb
  - by: unknown agent (hc t1vd)
- 2026-12-12T17:17:10Z · advance · accept → done · native:archived ^t-67f777
  - native_change: remove-the-duplicate-context-pi-extension-delete-pi-extensions-context-usage-ts-tob-22-and-drop-it-from-fledge-toml-s
  - gate: native:archived
  - revision: 9ad0e6db8ed01eafa612c598b8bf094a5cd7cb8b
  - by: unknown agent (hc t1vd)

Closed 2026-12-12: done.

## Receipts

```yaml
receipts:
  - id: 2026-12-12-remove-context-usage-verified
    claim: "The duplicate /context extension is gone and nothing regressed: pi-extensions/ holds only omlx-status.ts, tob.test.ts, tob.ts (context-usage.ts deleted); fledge.toml's install task and specs/pi name no context-usage.ts or REQ-pi-7; specsync check --spec pi passed; fledge run test-pi green (fail 0, 2.1s); the installed duplicate in the user Pi extensions directory was removed earlier the same day, leaving pi-context-view as the single /context provider."
    result: passed
    revision: caa3e524aea5c38252c902d171b76fe78d68a203
    environment: local
    content: 53d2355476a3da38b03a4e7e97841bca20c633c8bab3fe6cb10d943027e6f6f5
    criteria: TOB-22
    observed: 2026-12-12T17:09:52Z
    actor: unknown agent (hc t1vd)
```
