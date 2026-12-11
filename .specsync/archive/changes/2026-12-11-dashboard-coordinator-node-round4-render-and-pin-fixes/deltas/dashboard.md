## Modified

### REQUIREMENT REQ-dashboard-3

The team/server node diagram's coordinator node between Leif and oMLX :8000
SHALL render the team roster's orchestrator member — its label as the node
title, its ROLE as the visible subtitle (never a doubled seat line — the
seat lives in the member row and the hover tooltip) —
and SHALL NEVER hard-code a model name for that node (Leif, 2026-12-10: GLM
orchestrates; no Herdr template runs Claude). All other REQ-dash-4 diagram
requirements are unchanged. Satisfies the dashboard roster-render rule.

Acceptance Criteria:
- The shipped-default diagram carries the orchestrator member's label and role in the
  coordinator node, and never `>Claude<`.
- The page still starts `<!doctype html>` with the refresh meta (existing pins hold).

