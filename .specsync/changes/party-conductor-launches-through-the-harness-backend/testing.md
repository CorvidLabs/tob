# Testing notes

Planned evidence:

- Unit: the switch command resolves and prints the live backend; mixed-party
  refusals stay honest; the launch path names `tob harness run` semantics.
- Daemon ownership: a rune session started by the conductor is readable and
  stoppable by a later tob process (test where the machine allows; live check
  otherwise, recorded as evidence).
- Bench: one identical task per backend; party tok/s from the PartyDps sampler
  (the `agent status` sampler), recorded per backend.
- Full `swift test` suite green.
- `specsync check` exit 0.
