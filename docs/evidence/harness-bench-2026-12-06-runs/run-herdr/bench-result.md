# Bench result

## Purposes

- **alpha.swift:** A token-bucket rate limiter that stores up to `capacity` tokens, spends them via `take(_:)`, and restores them over time in `refill(elapsed:)`.
- **beta.swift:** A moving average over a bounded window that keeps at most the most recent `size` values and computes their mean via the `average` property.
- **gamma.swift:** A fixed-capacity integer ring buffer that overwrites the oldest entry when full while maintaining a running `count` and cached `sum`.

## Counts

Counting rule: every `func` declaration (initializers are not `func` declarations, so they are excluded) plus every `var` with a getter body (computed properties); stored properties excluded.

| File | Funcs | Computed properties | Count |
|---|---|---|---|
| alpha.swift | 2 (`take`, `refill`) | 0 (`tokens` is stored, `private(set)`) | 2 |
| beta.swift | 1 (`add`) | 1 (`average`) | 2 |
| gamma.swift | 1 (`push`) | 0 (`storage`, `head`, `count`, `sum`, `capacity` are all stored) | 1 |

total: 5
