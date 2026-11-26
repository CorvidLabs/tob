---
change: image-generate-forwards-sigterm-sigint-to-its-python-child-so-a-cancelled-generation-stops
artifact: docs
---

# Docs

No user-facing documentation change in this change. The observable
behaviour is one stderr line and the conventional exit codes on cancel
(143 / 130), which the requirements delta (REQ-core-26) and the tests
cover; `tob image generate` gains no flag, so its help text is unchanged.
The live-cancel acceptance for quest q-3 (Esc in Pi, SIGTERM from a
supervisor, and the comfyui cleanup of q-3-2) is recorded in the quest and
session records at ship time, not in the module docs.
