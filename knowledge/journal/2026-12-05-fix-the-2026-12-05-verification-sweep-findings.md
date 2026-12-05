---
id: 2026-12-05-fix-the-2026-12-05-verification-sweep-findings
title: Fix the 2026-12-05 verification-sweep findings
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-12-05
time: 2026-12-05T15:55:04Z
kind: shipped
links:
  - .chough/archive/sessions/2026-12-05-sweep-fixes.md
  - .specsync/archive/changes/2026-12-05-fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams/
record: .chough/archive/sessions/2026-12-05-sweep-fixes.md
actor:
  - terminal: t14z
---
# Fix the 2026-12-05 verification-sweep findings

Fix the 2026-12-05 verification-sweep findings: README command-surface accuracy (agent party, vault sync, agent status flags, providers rows, timeout default, ledger ci-sync, Qwen4 names, onboard row, rune consistency, orphan row), ARCHITECTURE.md rune-backend diagrams and status table, DESIGN-harness-layer rune diagrams, DESIGN-party-layer council section; then code fixes: agent party refusal, tob env model refresh, PartyDps hcBinary fallback

Why: leif decided "sweep fixes ready for review: docs match the shipped surface; tob agent verb-led forms refuse; env roster refreshed; 520/0": "all of it now fan out" (pi chat (pi harness session t14z), 2026-12-05 ~09:00…

Verified: review round 3 fixes: strict refusal test (ExitCode(1) asserted; only party/council reach Agent.run) + positive bare-status roster guard; AgentCouncil dropped from Agent's subcommands (dead code), council…

Read more: [the story](../../.chough/archive/sessions/2026-12-05-sweep-fixes.md) · [the archived change](../../.specsync/archive/changes/2026-12-05-fix-the-2026-12-05-verification-sweep-findings-readme-command-surface-accuracy-and-doc-diagrams/)
