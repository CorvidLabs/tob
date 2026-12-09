import Foundation
// Gamma: a small ring buffer of integers with a sum cache.
struct RingBuffer {
    private var storage: [Int]
    private var head = 0
    private(set) var count = 0
    private(set) var sum = 0
    let capacity: Int
    init(capacity: Int) {
        self.capacity = max(1, capacity)
        self.storage = Array(repeating: 0, count: self.capacity)
    }
    mutating func push(_ value: Int) {
        if count == capacity {
            sum -= storage[head]
        } else {
            count += 1
        }
        storage[head] = value
        sum += value
        head = (head + 1) % capacity
    }
}
