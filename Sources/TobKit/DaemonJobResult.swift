import Foundation

/// The outcome of driving one job, for logging and state.
public struct DaemonJobResult: Sendable, Equatable {
    public let job: String
    public let seat: String
    public let schedule: String
    public let outcome: String
    /// Fixed reason class for the log line (REQ-daemon-6): seat-unresolved,
    /// spawn-failed, wait-failed, daemon-error, unknown — never seat output.
    public let reason: String?
    /// Bounded, single-line detail for `daemon-state.json` only; never logged.
    public let detail: String?

    public init(job: String, seat: String, schedule: String, outcome: String, reason: String? = nil, detail: String? = nil) {
        self.job = job
        self.seat = seat
        self.schedule = schedule
        self.outcome = outcome
        self.reason = reason
        self.detail = DaemonJobResult.sanitize(detail)
    }

    /// Single-line, bounded: the state file must stay parseable and the
    /// detail must never carry a seat's multi-line output.
    static func sanitize(_ text: String?) -> String? {
        guard var t = text?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else { return nil }
        t = t.replacingOccurrences(of: "\r\n", with: " ")
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
        if t.count > 200 { t = String(t.prefix(200)) + "…" }
        return t
    }

    /// The one log line for this run (REQ-daemon-6: timestamp, job, seat,
    /// schedule, outcome, fixed reason class — never task text, cwd, seat
    /// output, or environment).
    public func logLine(now: Date = Date()) -> String {
        let formatter = ISO8601DateFormatter()
        var line = "\(formatter.string(from: now)) job=\(job) seat=\(seat) schedule=\(schedule) outcome=\(outcome)"
        if let reason, !reason.isEmpty { line += " reason=\(reason)" }
        return line
    }
}
