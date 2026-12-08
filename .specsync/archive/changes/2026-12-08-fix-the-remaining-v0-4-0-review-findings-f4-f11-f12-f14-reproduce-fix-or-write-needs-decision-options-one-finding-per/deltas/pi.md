# Delta — pi

Remaining v0.4.0 review findings that touch this module. No requirement text is
modified; the fixes close behaviour gaps against the existing spec. One finding per
commit, each with a test failing before and passing after (TOB-9); full `swift test`
green; CHANGELOG [Unreleased] + README updated to match shipped behaviour.

(provider off-argv keys)

docs/DESIGN-provider-layer.md (F12 residual: "there must be a command to store a key
off argv", and the masked-key 401 caution).

## Modified

### SPEC SECTION Public API

A provider key SHALL be storable by a command (never only via argv), and a 401 SHALL
report a masked key so no secret reaches output (TOB-4).
