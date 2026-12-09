---
change: create-the-release-object-in-the-release-workflow-when-missing-then-upload-the-assets
artifact: context
---

# Context

The v0.6.0 tag push (2026-12-09) failed at "Attach to the release" with
"release not found": `gh release upload` assumes the release object already
exists, but nothing in the workflow (or the tag push itself) creates it. The
release object had to be created by hand (`gh release create v0.6.0`) before
the re-run could upload the assets. This change makes the workflow
self-sufficient: create the release when missing, then upload.
