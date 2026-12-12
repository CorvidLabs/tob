import Foundation

import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

// MARK: - RuneSendOutcome

/**
 * The answer to one in-flight send: settled, timed out, matched a
 * `--wait-for-regex`, or ended by a child exit.
 *
 * Swift port of the decision values `Rune::Session::Supervisor#settle_pending`
 * merges into the send reply (`settled` / `matched` / `timed_out` /
 * `regex_timed_out` / `child_exited`).
 */
public struct RuneSendOutcome: Equatable {
    public let settled: Bool
    public let matched: Bool?
    public let timedOut: Bool
    public let childExited: Bool
    public let regexTimedOut: Bool

    public init(settled: Bool, matched: Bool?, timedOut: Bool, childExited: Bool, regexTimedOut: Bool) {
        self.settled = settled
        self.matched = matched
        self.timedOut = timedOut
        self.childExited = childExited
        self.regexTimedOut = regexTimedOut
    }

    public static func settled(matched: Bool? = nil, childExited: Bool = false) -> RuneSendOutcome {
        RuneSendOutcome(settled: true, matched: matched, timedOut: false, childExited: childExited, regexTimedOut: false)
    }

    public static func timedOut(regex: Bool) -> RuneSendOutcome {
        RuneSendOutcome(settled: false, matched: regex ? false : nil, timedOut: true, childExited: false, regexTimedOut: false)
    }

    public static func regexTimedOut() -> RuneSendOutcome {
        RuneSendOutcome(settled: false, matched: false, timedOut: false, childExited: false, regexTimedOut: true)
    }
}

// MARK: - PendingSend

/**
 * Swift port of `rune/session/pending_send.rb` — one in-flight `send` and the
 * decision of when it has been answered.
 *
 * Everything here is a pure decision procedure: it is handed the bytes that
 * have arrived and the facts the loop knows (the clock, whether the child is
 * gone, whether the input has been submitted) and returns an outcome or `nil`
 * for "keep waiting". No IO, no pty, no socket — the loop that owns the pty is
 * the only thing that calls it, which is what lets the rules be tested without a
 * process.
 */
public final class RunePendingSend: @unchecked Sendable {
    /// How long after a send a prefix-of-the-input may still be assumed to be
    /// the pty's own echo. A cooked-mode echo lands in single-digit milliseconds;
    /// this is deliberately generous against load.
    public static let echoGraceSeconds: Double = 0.5

    /// How long one `--wait-for-regex` match may run.
    public static let regexMatchTimeout: Double = 0.25

    /// How much output is scanned for an echo before the search is abandoned.
    public static let echoSearchLimit: Int = 256 * 1024

    /// How much of the child's output one `--wait-for-regex` pattern is matched
    /// against: the most recent this many characters, not the whole turn.
    public static let matchWindowBytes: Int = 256 * 1024

    /// How far past the window the match may grow before being trimmed back.
    public static let matchWindowSlack: Int = 64 * 1024

    /// How far back into already-scanned output each tick re-reads. Longer
    /// patterns are the documented limitation.
    public static let matchSpan: Int = 32 * 1024

    public private(set) var cursor: Int
    public private(set) var busyAtSend: Bool

    private var echo: RunePendingSendEcho
    private var fresh = ""
    private var located = false
    private var pendingEcho = ""
    private var searched = false
    private var provisional: String? = nil
    private var window = ""
    private var length = 0
    private var scanned = 0
    private var sawOutput = false
    private var regex: NSRegularExpression?
    private var settleMs: Int
    private var timeoutMs: Int
    private var sentAt: Double
    private var deadline: Double
    private var submitted = false
    private var childFinished = false
    private var lastOutputAt: Double?

    public init(
        cursor: Int,
        echo: String,
        now: Double,
        settleMs: Int,
        timeoutMs: Int,
        regex: NSRegularExpression?,
        busyAtSend: Bool
    ) {
        self.cursor = cursor
        self.busyAtSend = busyAtSend
        self.echo = RunePendingSendEcho(text: echo)
        self.settleMs = settleMs
        self.timeoutMs = timeoutMs
        self.sentAt = now
        self.deadline = now + (Double(timeoutMs) / 1000.0)
        self.regex = regex
        self.located = echo.isEmpty
        self.provisional = nil
    }

    /// Takes the bytes that have arrived since the last call — not the whole
    /// slice — and folds them into everything this send needs to decide.
    ///
    /// Must be called every tick, including with nothing new: the echo grace
    /// window expiring is a decision in its own right, and a send whose child
    /// has gone silent still has to reach it.
    ///
    /// Returns whether anything new arrived.
    public func absorb(fresh: String, now: Double) -> Bool {
        let text = fresh.replacingOccurrences(of: "\r", with: "")
        if located {
            extendWindow(text: text)
        } else {
            sift(text: text, now: now)
        }
        return !text.isEmpty
    }

    /// The outcome for this tick, or `nil` to keep waiting.
    ///
    /// Ordered by precedence: an explicit regex match beats the clock, the hard
    /// cap beats a settle that has not happened yet, and a child that exited ends
    /// the wait whatever the settle window says.
    public func outcome(
        now: Double,
        childFinished: Bool,
        submitted: Bool,
        lastOutputAt: Double?
    ) -> RuneSendOutcome? {
        self.childFinished = childFinished
        self.submitted = submitted
        self.lastOutputAt = lastOutputAt

        if !submitted {
            // Nothing that has already arrived can be an answer to input that
            // has not been submitted yet, so while the terminator is still owed
            // only the hard limits apply.
            return limits(now: now, childFinished: childFinished)
        }

        var matched: Bool?
        if self.regex != nil {
            matched = regexMatched()
            if matched == nil, now - sentAt > Self.regexMatchTimeout {
                return RuneSendOutcome.regexTimedOut()
            }
        } else {
            matched = false
        }
        if matched == nil { return RuneSendOutcome.regexTimedOut() }
        if matched == true { return .settled(matched: true) }
        if now >= deadline { return RuneSendOutcome.timedOut(regex: regex != nil) }
        if childFinished { return .settled(matched: false, childExited: true) }
        // Quiet does not answer a send that is waiting for a pattern; it answers
        // a plain send once the settle window has gone quiet.
        if regex != nil { return nil }
        if quietEnough(now: now, lastOutputAt: lastOutputAt) { return .settled() }
        return nil
    }

    // MARK: - settle rules

    private func limits(now: Double, childFinished: Bool) -> RuneSendOutcome? {
        if now >= deadline { return RuneSendOutcome.timedOut(regex: regex != nil) }
        if childFinished { return .settled(matched: nil, childExited: true) }
        return nil
    }

    private func quietEnough(now: Double, lastOutputAt: Double?) -> Bool {
        guard sawOutput || (provisional?.isEmpty == false) else { return false }
        guard let lastOutputAt else { return false }
        return (now - lastOutputAt) >= (Double(settleMs) / 1000.0)
    }

    /// True on a match, false on none. The pattern is matched against the most
    /// recent `matchWindowBytes` of post-echo output, resumed from the last
    /// scan position so a long pattern is not re-scanned from the top.
    private func regexMatched() -> Bool? {
        guard let regex = self.regex else { return false }
        let text = matchable
        guard !text.isEmpty else { return false }
        let start = Swift.max(scanned - Self.matchSpan, 0)
        scanned = text.count
        let length = Swift.max(0, text.count - start)
        let range = NSRange(location: start, length: length)
        return regex.firstMatch(in: text, range: range) != nil
    }

    /// The text a `--wait-for-regex` pattern is matched against this tick.
    public var matchable: String {
        return located ? window : (provisional ?? "")
    }

    // MARK: - echo / window bookkeeping

    private func sift(text: String, now: Double) {
        if text.isEmpty {
            // Nothing new arrived, but the echo grace expiry is a decision in
            // its own right and has to be reached even on quiet ticks.
            provisional = withinEchoGrace(now: now) ? nil : pendingEcho
            return
        }
        pendingEcho += text
        if let boundary = searchForEcho(text) {
            located = true
            provisional = nil
            let beyond = suffix(of: pendingEcho, from: boundary)
            pendingEcho = beyond
            window += beyond
            length = window.count
            scanned = 0
            trimWindow()
        } else if pendingEcho.count > Self.echoSearchLimit {
            located = true
            provisional = nil
            window += pendingEcho
            pendingEcho = ""
            length = window.count
            scanned = 0
            trimWindow()
        } else {
            provisional = withinEchoGrace(now: now) ? nil : pendingEcho
        }
    }

    private func searchForEcho(_ text: String) -> Int? {
        if text.isEmpty && searched { return nil }
        searched = true
        return echo.endsAt(arrived: pendingEcho)
    }

    private func withinEchoGrace(now: Double) -> Bool { (now - sentAt) < Self.echoGraceSeconds }

    private func extendWindow(text: String) {
        guard !text.isEmpty else { return }
        sawOutput = sawOutput || hasPrinted(text)
        window += text
        length += text.count
        trimWindow()
    }

    private func trimWindow() {
        while window.count > Self.matchWindowBytes + Self.matchWindowSlack {
            let cut = Swift.max(0, window.count - Self.matchWindowBytes)
            window = suffix(of: window, from: cut)
            length = window.count
            scanned = Swift.max(0, scanned - cut)
        }
    }

    private func hasPrinted(_ text: String) -> Bool {
        !text.isEmpty && !text.allSatisfy { $0.isWhitespace }
    }

    private func suffix(of text: String, from offset: Int) -> String {
        guard offset < text.count else { return "" }
        var out = ""
        out.reserveCapacity(text.count - offset)
        for character in Array(text).dropFirst(offset) { out.append(character) }
        return out
    }
}

// MARK: - PendingSend echo

/**
 * Where the pty's echo of one send's input ends, and what lies past it.
 *
 * Its own class because "find the input in the output" turned out to be the hard
 * half of deciding when a send is answered, and because it is pure text: given
 * the same bytes it gives the same answer, with no clock, no socket and no pty in
 * the way.
 */
public final class RunePendingSendEcho: @unchecked Sendable {
    private let text: String
    private var cachedCondensedEcho: String? = nil

    public init(text: String) { self.text = text }

    public func isEmpty() -> Bool { text.isEmpty }

    /// The character offset just past the echo, or nil while no copy of the
    /// input has been found in what has arrived.
    public func endsAt(arrived: String) -> Int? {
        if text.isEmpty { return 0 }
        if let range = arrived.range(of: text), range.lowerBound < range.upperBound {
            return arrived.distance(from: arrived.startIndex, to: range.upperBound)
        }
        // A verbatim echo is the exception, not the rule: a child that transforms
        // the echo produces no such substring at all (a python REPL repaint, a
        // readline wrap split). Fall back to a condensed copy of both.
        let condensedArrived = Self.condense(arrived)
        let condensedEcho = condensedEcho()
        if !condensedEcho.isEmpty, let range = condensedArrived.range(of: condensedEcho), range.lowerBound < range.upperBound {
            let end = condensedArrived.distance(from: condensedArrived.startIndex, to: range.upperBound)
            let boundary = Self.printedBoundary(of: arrived, through: end)
            return boundary
        }
        return nil
    }

    private func condensedEcho() -> String {
        if let cached = cachedCondensedEcho { return cached }
        let condensed = Self.condense(text)
        cachedCondensedEcho = condensed
        return condensed
    }

    /// The original-text offset just past the character that ends the echo's
    /// condensed copy.
    private static func printedBoundary(of text: String, through condensedEnd: Int) -> Int? {
        let chars = Array(text)
        var condensedPos = 0
        var index = 0
        while index < chars.count {
            if let length = RuneTextSanitizer.ansiSequenceLength(in: chars, at: index) { index += length; continue }
            let character = chars[index]
            if !character.isWhitespace {
                condensedPos += 1
                if condensedPos == condensedEnd { return index + 1 }
            }
            index += 1
        }
        return nil
    }

    /// The text with escape sequences stripped and whitespace removed — what a
    /// transformed echo looks like when compared against the input.
    private static func condense(_ text: String) -> String {
        let chars = Array(text)
        var out = ""
        out.reserveCapacity(text.count)
        var index = 0
        while index < chars.count {
            if let length = RuneTextSanitizer.ansiSequenceLength(in: chars, at: index) { index += length; continue }
            let character = chars[index]
            if !character.isWhitespace { out.append(character) }
            index += 1
        }
        return out
    }
}

// MARK: - PromptScanner

/**
 * The "is the last thing on screen a prompt" rule, extracted so the runner and
 * sessions share one definition instead of two that can drift.
 *
 * Introduced with prompt detection; sessions report it as advisory metadata
 * and never gate a reply on it — settle time is the primary completion signal.
 */
public enum RunePromptScanner {
    /// Upper bound on how much of the final line is fed to the prompt patterns.
    /// Prompt lines are short; the bound only exists so a long non-prompt line
    /// (a big pasted turn, say) is not re-regex-scanned every tick.
    public static let promptScanLimit = 8192

    /// Whether the last non-blank line of the transcript looks like a prompt.
    ///
    /// Only the tail of the transcript can hold the current prompt line, so
    /// the line scan starts there instead of rescanning the whole transcript
    /// on every tick — that would be quadratic in the turn length (a 12MB turn
    /// must not be re-scanned per chunk).
    public static func promptAtEnd(_ text: String?) -> Bool {
        guard let text, !text.isEmpty else { return false }
        var lineStart = text.startIndex
        var lineEnd = text.endIndex
        if let nl = text.lastIndex(of: "\n") { lineStart = text.index(after: nl) }
        var regionStart = lineStart
        var regionEnd = lineEnd
        if text.distance(from: lineStart, to: lineEnd) > Self.promptScanLimit {
            regionStart = text.index(lineEnd, offsetBy: -Self.promptScanLimit)
        }
        var sub = text[regionStart..<regionEnd]
        var trimmed = sub.trimmingCharacters(in: .whitespacesAndNewlines)
        while trimmed.isEmpty && regionStart > text.startIndex {
            // The final line was blank; fall back to the line before it.
            var prevNL: String.Index? = nil
            var scan = text.startIndex
            while scan < regionStart {
                if text[scan] == "\n" { prevNL = scan }
                scan = text.index(after: scan)
            }
            if let prevNL = prevNL { regionEnd = prevNL; regionStart = text.startIndex } else { return false }
            sub = text[regionStart..<regionEnd]
            trimmed = sub.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return RunePromptDetector.detect(trimmed)
    }
}
