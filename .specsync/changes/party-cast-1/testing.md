# Testing

- Unit tests: seats reader (missing/empty/malformed config), roster honesty
  (no-evidence sheet at level 0), cast refusal paths, outcome persistence
  across processes (spawn a child that writes, parent reads), council
  verdict collection (two agreeing, two disagreeing), XP award mapping.
- The real commands are tested the way they ship: handler-level, with the
  test env pinned (unset TOB_* in the body, restore in defer).
- swift test full suite green; chough cases check exit 0.
