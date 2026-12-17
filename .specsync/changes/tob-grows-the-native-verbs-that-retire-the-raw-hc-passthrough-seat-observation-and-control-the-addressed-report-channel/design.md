---
change: tob-grows-the-native-verbs-that-retire-the-raw-hc-passthrough-seat-observation-and-control-the-addressed-report-channel
artifact: design
---

# Design

No visual surface: this change is CLI verbs and a library seam (the Harness
trait, the GitWriterGuard hold records). There is nothing to prototype or
render; the design lives in the requirement deltas (deltas/core.md) and the
plan (plan.md). The one structural decision worth recording: the writer hold
for a backgrounded task is a session record (name/address, boot id, recorded
time) beside the pid records in the guard's rendezvous directory, written
before the pid record is removed, so there is never a window where the
checkout is held by nothing.
