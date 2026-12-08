---
id: 2026-12-06-hosted-runner-flip-the-working-record
title: "Hosted-runner flip: the working record"
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-12-06
time: 2026-12-06T01:40:55Z
kind: shipped
links: []
actor:
  - terminal: t14z
---
# Hosted-runner flip: the working record

PR #92 (flip-public-runners) took main's self-hosted CI to hosted-only through corvid-agent review rounds. Real causes behind the hosted failures, not flakes: macos-15's default Xcode 16.4 cannot resolve swift-log tools-6.2 — DEVELOPER_DIR=Xcode_26.3 pins build and release (ce1c138); the live-suite rune-leg stop step consults hc, absent on a hosted runner — its before-count is the run-tag scan instead (efa50ec); the stop selftest leaked a tagged pid because the CLT python3 stub forks Python.app late — the selftest is /bin/sleep with the tag as argv0 and the teardown sweep is scoped to the selftest suffix so it can never reap a real leaked seat (1b9be2c). REQ-ci-1 re-pointed at the post-switch criteria via the archived change retire-the-stale-pre-switch-...; HarnessRealPathTests split per Leif's call (real-hc tests skip honestly without hc, portable tests run everywhere). SECURITY.md reporting is single-channel, no email fallback (2870fa7). Hosted CI green post-#91-rebase: 521 tests, 7 skips, 0 failures (run 47592932525).

