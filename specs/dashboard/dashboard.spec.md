---
module: dashboard
version: 1
status: draft
files:
  - Sources/TobKit/Dashboard.swift
  - Sources/TobKit/DashboardQuests.swift
  - Sources/TobKit/DashboardUsageTrend.swift
  - Sources/TobKit/DashboardParty.swift

db_tables: []
depends_on: []
---

# Dashboard

## Purpose

Document this module's responsibility, inputs, outputs, and ownership boundaries.

## Public API

Clarified wording only (no behavior change): the module's owned sources that
this change's diff touches are covered by the core change (REQ-core-54); the
spec's own requirements, invariants and behavioral examples are unchanged.

## Invariants

1. Define an invariant that must remain true for supported inputs.

## Behavioral Examples

The party cast SHALL keep members' distinct independence weights, SHALL queue rather
than downgrade when a seat is unavailable, and the degraded path SHALL be named in the
output rather than silently substituted.

## Error Cases

| Condition | Behavior |
|-----------|----------|

## Dependencies

### Consumes

| Module | What is used |
|--------|-------------|

### Consumed By

| Module | What is used |
|--------|-------------|

## Change Log

| Date | Author | Change |
|------|--------|--------|
