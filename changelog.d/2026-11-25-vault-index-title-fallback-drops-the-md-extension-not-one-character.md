# 2026-11-25 — vault index title fallback drops the .md extension, not one character

`Vault.title(ofFile:)` trimmed one character off the file name instead of the
`.md` extension, so an untitled `My Note.md` indexed as `My Note.m`. It now
drops exactly the `.md` suffix (and keeps the guard that a name reduced to
empty falls back to the name). `tob vault index` therefore lists untitled
notes under their full file-name stem.

Covered by `testIndexTitleFallbackDropsTheMdExtensionNotOneCharacter`
(real temp files through the real function, plus the end-to-end
`indexEntries` list) and a real-path run of the built CLI against a scratch
vault.
