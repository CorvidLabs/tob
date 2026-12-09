import Foundation
// Alpha: a tiny token bucket limiter.
struct TokenBucket {
    let capacity: Int
    private(set) var tokens: Int
    let refillPerSecond: Double
    init(capacity: Int, refillPerSecond: Double) {
        self.capacity = capacity
        self.tokens = capacity
        self.refillPerSecond = refillPerSecond
    }
    mutating func take(_ n: Int) -> Bool {
        guard tokens >= n else { return false }
        tokens -= n
        return true
    }
    mutating func refill(elapsed: Double) {
        tokens = min(capacity, tokens + Int(elapsed * refillPerSecond))
    }
}
