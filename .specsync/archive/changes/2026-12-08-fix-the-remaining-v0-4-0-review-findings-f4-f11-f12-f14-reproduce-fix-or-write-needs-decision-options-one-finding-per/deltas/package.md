# Delta — package

Remaining v0.4.0 review findings that touch this module. No requirement text is
modified; the fixes close behaviour gaps against the existing spec. One finding per
commit, each with a test failing before and passing after (TOB-9); full `swift test`
green; CHANGELOG [Unreleased] + README updated to match shipped behaviour.

(wording drift)

Same class as F13 (d128b0d): agent help, panel wording, or hints drifting from the
documented surface. Fix, or write needs-decision options in this change's docs.md.

## Modified

### SPEC SECTION Behavioral Examples

Help and hint text SHALL match the documented surface (TOB-1, TOB-2).
