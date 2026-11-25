# 2026-11-25 — vault index titles drop surrounding YAML quotes

`frontMatterTitle` returned the raw value after `title: `, so a note with
`title: "My Note"` (or `title: 'My Note'`) was indexed with its YAML
quotes. A title surrounded by one matching pair of quotes is now indexed
as the quoted scalar's contents; unquoted titles and unbalanced quote
marks are left untouched, and an empty quoted value falls back to the
file-name rule.

Covered by `testFrontMatterTitleDropsSurroundingYamlQuotes` (double,
single, unquoted, unbalanced, empty pair, and the end-to-end
`indexEntries` list) and a real-path run of the built CLI against a
scratch vault.
