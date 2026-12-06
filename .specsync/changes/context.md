# Context

Leif's order (2026-12-06): replace and remove Flint. Both Flint builds are
unloaded and deleted from oMLX; DeepSeek V4.1 Flash Coder is loaded and proved
itself on two live worker tasks (verified by diff and tests, cross-family
review pass). The shipped seats template, help text, dashboard roster and
current-seat docs still name Flint, so a fresh `tob onboard` would write a
seat pointing at a removed model. This change moves the shipped surface to
DeepSeek and Qwen4 and retires the flint templates.
