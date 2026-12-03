# Changelog — usage pay site keys off the parsed ArgumentParser structure

- **Fixed**: the usage pay site no longer re-parses argv with hand-rolled
  flag-skipping heuristics beside the real ArgumentParser parse; the verb and
  the target now come from the parsed command structure at the paying entry
  point, so a boolean flag in any position can no longer shift the keyed usage
  work item (`usage:<verb>:<target>`) and two flag positions can no longer key
  different work items for the same write.
- **Fixed**: agent driving entries reached through the documented name-first
  shape (`tob agent <seat> send <text>`) now key the sending work item from the
  parsed structure instead of scanning argv tokens.

Refs: the-usage-pay-site-stops-re-parsing-argv-with-heuristics-beside-the-real-argumentparser-parse-the-command-structure