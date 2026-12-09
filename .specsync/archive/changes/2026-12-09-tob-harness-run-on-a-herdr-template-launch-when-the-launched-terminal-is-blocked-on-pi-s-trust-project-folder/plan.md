---
change: tob-harness-run-on-a-herdr-template-launch-when-the-launched-terminal-is-blocked-on-pi-s-trust-project-folder
artifact: plan
---

# Plan

## Approach

1. HerdrHarness.spawn: after the launch, if the launch plan reports blocked
   (or the first wait says blocked), return the honest blocked outcome with a
   reason naming the cwd - `tob harness run` already maps .blocked to exit 9.
2. Task delivery: confirm the send path delivers the task as the first user
   turn once unblocked (herdr sends after launch; pin with a fake-client test
   that the task text is the delivered payload after body).
3. Tests: fake hc client asserting (a) blocked launch surfaces the honest
   blocked outcome fast, (b) task ordering body-then-task.

## Out of scope

- The rune path (already pinned by T1's test); hc itself; pi's trust store.

## Steps

1. Implement the fail-fast + message; add the fake-client tests.
2. swift build/test green; lint clean; specsync change check; commit.

## Risks

- hc's blocked reason string may differ per version: match on the exit-9
  blocked status, not prose.

## Constraints consulted

- HerdrHarness launch-plan shape (HarnessRunResult/launchPlan) and the
  existing .blocked -> exit 9 mapping in tob harness run.
- The rune path's existing body-then-task pin (T1).
- The trust dialog is a security boundary: never auto-answered by code.
