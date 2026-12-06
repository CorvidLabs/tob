# Delta — core

## Added

### REQUIREMENT REQ-core-52

The party conductor SHALL launch seats through `tob harness run`, so the
seat's `harness` binding is the backend that starts the seat; the conductor's
own path SHALL NOT shell out to `hc run` conventions. One command SHALL switch
the whole party between the herdr and rune backends and SHALL print which
backend is live, honoring each seat's binding and refusing a mixed round
honestly. Rune sessions the conductor starts SHALL be owned by the tob daemon:
they SHALL survive the tob process that requested the launch, and a later tob
process SHALL be able to read and stop them. One identical task SHALL be run
on each backend with party tok/s recorded from the same sampler `tob agent
status` uses (PartyDps).

Acceptance Criteria:
- The conductor's party launch path starts seats through `tob harness run`
  semantics with the seat's `harness` binding as the backend; no `hc run`
  call remains in the conductor's path.
- The switch command flips the party between herdr and rune, prints the live
  backend by name, and refuses a mixed party with a plain message naming the
  seats and their bindings.
- A rune session started by the conductor is still readable and stoppable by
  a tob process started after the requesting one exited (daemon-owned).
- One identical task runs on each backend; the party report records tok/s per
  live seat from the PartyDps sampler, per backend.
- The full test suite stays green.
