# Delta — dashboard

Remaining v0.4.0 review findings that touch this module. No requirement text is
modified; the fixes close behaviour gaps against the existing spec. One finding per
commit, each with a test failing before and passing after (TOB-9); full `swift test`
green; CHANGELOG [Unreleased] + README updated to match shipped behaviour.

(party solo-machine independence)

docs/DESIGN-party-layer.md (council Fable note): solo-machine independence — distinct
weights, queue-not-downgrade, the named degraded path.

## Modified

### SPEC SECTION Behavioral Examples

The party cast SHALL keep members' distinct independence weights, SHALL queue rather
than downgrade when a seat is unavailable, and the degraded path SHALL be named in the
output rather than silently substituted.
