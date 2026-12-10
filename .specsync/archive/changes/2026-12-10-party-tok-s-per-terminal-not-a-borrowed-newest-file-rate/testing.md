# Testing

- Full suite: 662 tests, 1 skipped, 0 failures (branch q7-party-tps).
- New pins:
  - `testPartySeatsSharedCwdTerminalsGetTheirOwnSessionRates` — fails
    without the anchor selector (both rows borrowed the newest writer).
  - `testPartySeatsNonPiTerminalShowsTheMissingMarkerNotABorrowedRate` —
    fails without the agent-kind skip.
- Live verification on this Mac: 14 herdr rows; zsh/grok rows render the
  marker; the pi terminal with a live session renders its own rate.
