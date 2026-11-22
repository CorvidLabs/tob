---
kind: session
id: 2026-11-22-fix-q1
aliases: [fix-q1]
objective: "Fix q-1: tob image generate --backend comfyui saves a PNG"
intent_scope: ""
modules: []
stage: intent
stage_status: active
iteration: 1
callers: []
native_change: ""
pr: ""
criteria: [TOB-9, TOB-6, TOB-2]
requirements: [REQ-image-7, REQ-image-8]
cases: []
design: []
files:
  - Sources/TobKit/ComfyUI.swift
  - Tests/TobKitTests/ComfyUIFixtures.swift
  - Tests/TobKitTests/ComfyUITests.swift
  - Sources/<redacted:host-name>/<redacted:host-name>.swift
observations: []
bugs: []
blockers: []
waiting_on_human: []
run_consents: []
next: Read scoped intent and native status, then choose the next action within the authorized scope.
---
# Fix q-1: tob image generate --backend comfyui saves a PNG

## Goal

Fix q-1: tob image generate --backend comfyui saves a PNG

## Where it stands

## Decisions and why

## What was verified

## Open threads

## Timeline

- 2026-11-22T22:15:45Z · start · intent → intent · fix-q1 ^t-a9a239
  - revision: bd5f748b4783191aff382becb4d0514897829cb2
  - by: unknown agent (hc t14g)
