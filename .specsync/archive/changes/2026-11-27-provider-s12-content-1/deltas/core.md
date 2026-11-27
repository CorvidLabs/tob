# Delta — core

provider-s12-content-1: restore the First implementation slice section's canonical content.

## Modified

### SPEC SECTION First implementation slice

- The section describes the slice itself: §12 of docs/DESIGN-provider-layer.md
  states the 0.3.2-sized first implementation slice (Fable r7) —
  `ProviderRegistry` (read + validate `providers.toml`, resolve per §4: seat
  binding → built-in `omlx` default, no global selection, F3, with the
  origin-bound key contract of §3.3) + `tob providers list` + `tob providers
  test` (the generic probe of §6: `GET <base>/models` with the resolved key).
  Deferred: `providers add`, any global selection surface, cloud worked
  examples beyond the default profile, the design's open questions. Tests use
  a URLProtocol-level fake — no live server, no mock server process.
