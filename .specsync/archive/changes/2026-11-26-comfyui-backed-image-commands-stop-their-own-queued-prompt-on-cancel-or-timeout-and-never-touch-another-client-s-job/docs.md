---
change: comfyui-backed-image-commands-stop-their-own-queued-prompt-on-cancel-or-timeout-and-never-touch-another-client-s-job
artifact: docs
---

# Docs

No documentation file is in this change's declared path set, so this
change ships without a docs edit. The cancel/timeout semantics (own
prompt_id stopped, foreign jobs untouched, exit 143/130 on cancel and 1 on
timeout) belong in a short paragraph in `docs/COMFYUI.md`; that is a
one-paragraph follow-up (its own small change, or folded into the quest
wrap-up) and is deliberately not smuggled in here. No help-text change: no
new flag on `image generate` or `image 3d`. The live-acceptance record
(foreign job left untouched) goes into this change's testing.md at ship
time, per the quest's acceptance plan.
