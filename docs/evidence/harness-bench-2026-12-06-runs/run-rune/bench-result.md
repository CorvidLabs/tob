# Bench result

## Purposes

- **alpha.swift:** A token bucket rate limiter that grants or refuses token withdrawals and refills tokens over elapsed time up to a fixed capacity.
- **beta.swift:** A bounded-window moving average that keeps only the most recent N doubles and reports their mean.
- **gamma.swift:** A fixed-capacity ring buffer of integers that overwrites its oldest entry when full and maintains a running sum cache.

## Counts (funcs + computed properties)

| File | Funcs | Computed properties | Count |
|---|---|---|---|
| alpha.swift | 2 (`take`, `refill`) | 0 | 2 |
| beta.swift | 1 (`add`) | 1 (`average`) | 2 |
| gamma.swift | 1 (`push`) | 0 | 1 |

total: 5
