import Foundation
// Beta: a moving average of doubles, bounded window.
struct MovingAverage {
    private var window: [Double]
    let size: Int
    init(size: Int) {
        self.size = max(1, size)
        self.window = []
    }
    mutating func add(_ value: Double) {
        window.append(value)
        if window.count > size { window.removeFirst(window.count - size) }
    }
    var average: Double? {
        guard !window.isEmpty else { return nil }
        return window.reduce(0, +) / Double(window.count)
    }
}
