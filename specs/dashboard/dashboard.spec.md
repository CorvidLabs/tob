---
module: dashboard
version: 1
status: draft
files:
  - Sources/TobKit/Dashboard.swift

db_tables: []
depends_on: []
---

# Dashboard

## Purpose

The dashboard module owns the live one-screen HTML status page: `tob dashboard` (run/open/install/uninstall), the `DashboardCollector` single-pass data collection, the renderer, and the team-model mapping. Inputs are local state files, `hc ls`, `gh`, and the oMLX server; output is an atomically written `index.html` plus `state.json`.


## Public API

### Exported Functions

| Function | Parameters | Returns | Description |
|----------|-----------|---------|-------------|

### Exported Types

| Type | Description |
|------|-------------|

## Invariants

1. Each rebuild writes `index.html` and `state.json` atomically (temp file, rename).
2. Every data source is optional: a missing file, tool, or service yields an empty section, never a failed build.
3. The team shown is the three seated models; terminal-name inference applies only to `pi` agents.


## Behavioral Examples

### Scenario: Core behavior

- **Given** precondition
- **When** action
- **Then** result

## Error Cases

| Condition | Behavior |
|-----------|----------|
| Missing data dir | Created on first build |
| Unreachable ComfyUI | Section renders empty after the 3-s timeout |
| Unknown model in a scorecard row | Row dropped (team filter) |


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
