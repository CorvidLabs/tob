---
change: provider-layer-design-1
artifact: research
---

# Research

- tob README + REQ set: oMLX surface (status/report, /admin/api/usage) is main-key
  scoped and stays outside provider resolution.
- Fable r7 (2026-11-27): generic probe must be OpenAI-compatible GET /v1/models;
  default omlx-agents key ref is omlx-only; precedence ordering with pointer file.
- Existing providers in daily use: oMLX (127.0.0.1:8000/v1), cloud Claude/Kimi/Grok
  as advisor models — the profile shape must express both local and cloud.
