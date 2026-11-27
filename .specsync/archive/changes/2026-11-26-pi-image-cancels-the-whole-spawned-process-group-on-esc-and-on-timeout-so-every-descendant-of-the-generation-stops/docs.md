---
change: pi-image-cancels-the-whole-spawned-process-group-on-esc-and-on-timeout-so-every-descendant-of-the-generation-stops
artifact: docs
---

# Docs

No documentation file is in this change's declared path set, so this
change ships without a docs edit. The `docs/AGENTS.md` bullet describing
`/image` ("local image generation (model tokens never reach the prompt)")
gains a half-sentence at most ("Esc stops the whole generated process
tree") — a one-line follow-up, or fold into the quest wrap-up, rather than
smuggle an undeclared path in here. The user-visible contract (REQ-pi-4)
is unchanged, so no requirements-driven doc change is owed by this change
itself.
