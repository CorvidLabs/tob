import Foundation
import Darwin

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

// MARK: - RuneSession

/**
 * Swift port of the rune session core (`Rune::Session::Supervisor` and its
 * store): one named session's child process, its transcript, its pending send
 * and the send-and-settle decision.
 *
 * Stage 3 of the rune Swift port: the session layer that spawns the PTY child,
 * tracks its output through the ported parsers, settles a send on quiet /
 * prompt / regex / child-exit, and exposes the screen state the renderer
 * maintains.
 *
 * The supervisor is single-threaded by design (one poll loop that pumps the
 * pty and resolves at most one pending send per tick); this port keeps that
 * shape — the state below belongs to the thread driving the session and the
 * pending send is handed the facts each tick.
 */
public final class RuneSession: @unchecked Sendable {

    // MARK: - Supervisor constants

    public static let pollInterval: Double = 0.05
    public static let readChunkBytes: Int = 4096
    public static let defaultRows: Int = 40
    public static let defaultColumns: Int = 120
    public static let maxRows: Int = 300
    public static let maxColumns: Int = 1000
    public static let defaultSettleMs: Int = 800
    public static let submitDelay: Double = 0.25
    public static let defaultTimeoutMs: Int = 120_000
    public static let echoGraceSeconds: Double = 0.5
    public static let regexMatchTimeout: Double = 0.25
    public static let maxLogBytes: Int = 32 * 1024 * 1024
    public static let hardLogCeilingBytes: Int = 64 * 1024 * 1024
    public static let attachBacklogBytes: Int = 64 * 1024
    public static let exitSupervisorCrashed: Int = 70

    /// The SIGTERM→SIGKILL grace of the bounded stop, and the bounded reap
    /// window of it: a stop never blocks in waitpid — it signals the child's
    /// process group and reaps under a bound — because the blocking wait4 the
    /// master-close-only teardown used parked forever when the child survived
    /// the master close.
    private static let stopGraceSeconds: Double = 0.2
    private static let stopReapTimeoutSeconds: Double = 2.0

    // MARK: - Session identity

    public let name: String
    public let command: [String]
    /// The directory the session's PTY child runs in. `nil` inherits the
    /// launching process's cwd; the harness sets it from the caller's spawn cwd,
    /// and the child chdirs before exec — so a rune seat launches in the
    /// checkout it was given (one checkout per issue) rather than the
    /// conductor's cwd.
    public let cwd: URL?
    /// The session tag this session's PTY child carries as `TOB_SESSION_TAG`:
    /// the run-scoped identity of the session the spawn made, handed to the
    /// child env so it outlives the owning process (the conductor that spawned
    /// the session tears the session down before it exits; the tag is the
    /// identity a later stop step asserts gone — the rune backend is
    /// process-local, so only a tag can carry the run's identity past the owner).
    public let sessionTag: String?

    // MARK: - Session state

    public private(set) var transcriptText: String = ""
    public private(set) var transcriptBytes: Int = 0
    public private(set) var childFinished: Bool = false
    public private(set) var promptDetected: Bool = false
    public private(set) var exitCode: Int32?
    public private(set) var timedOut = false
    public private(set) var abortError: Error?

    private var master: Int32 = -1
    private var childPid: Int32 = -1
    private var decoder = RuneUTF8StreamDecoder()
    private var rawTranscript = ""
    private var cleanTranscript = ""
    private var lastOutputAt: Double?
    private var pending: RunePendingSend?
    private var submitAt: Double?
    private var pendingText: Bool = false
    private var stopping = false
    private var started = false
    private var startedAt: Double = 0

    // MARK: - Init

    public init(name: String, command: [String], cwd: URL? = nil, sessionTag: String? = nil) {
        self.name = name
        self.command = command
        self.cwd = cwd
        self.sessionTag = sessionTag
    }

    // MARK: - Lifecycle

    /**
     * Spawn the session's PTY child and record it as running. Returns a
     * `RuneResult`; a launch that never happened is a failure, not a success with
     * fields to check.
     */
    public func start() -> RuneResult {
        guard !started else { return .failure("Session already started.") }
        guard !command.isEmpty else { return .failure("No command specified. Usage: rune session start [--name=NAME] -- <command...>") }

        // Build the exec target in the parent: the child after fork must not
        // allocate (async-signal-safety).
        let prepared = RuneExecArgv.prepare(path: command[0], tokens: command)
        var master: Int32 = -1
        var slave: Int32 = -1
        // The PTY child carries the session tag as TOB_SESSION_TAG: set it on
        // the parent before the fork so the child inherits the tagged env it
        // execs with (the child env gets the tag; the owning process reaps the
        // session before it exits, and the tag outlives that owner).
        if let tag = sessionTag, !tag.isEmpty {
            setenv("TOB_SESSION_TAG", tag, 1)
        }
        let pid = forkpty(&master, &slave, nil, nil)
        if pid == 0 {
            _ = setsid()
            if let cwd = cwd {
                var chdirSucceeded = false
                cwd.path.withCString { pointer in
                    chdirSucceeded = chdir(pointer) == 0
                }
                if !chdirSucceeded { _ = _exit(127) }
            }
            _ = ioctl(slave, 0x540E, 0)
            _ = dup2(slave, 0)
            _ = dup2(slave, 1)
            _ = dup2(slave, 2)
            _ = close(master)
            RuneExecArgv.execPrepared(prepared)
        }

        started = true
        self.startedAt = ProcessInfo.processInfo.systemUptime
        self.master = master
        self.childPid = pid
        return .success([
            "action": "start",
            "name": name,
            "command": command,
            "child_pid": Int(pid),
            "state": "running",
        ])
    }

    private func waitForChild() -> Int32? {
        var status: Int32 = 0
        let rc = waitpid(childPid, &status, 0)
        if rc < 0 { return nil }
        let signaled = (status & 0x7F) != 0
        if signaled { return Int32(128 + Int((status >> 8) & 0x7F)) }
        return Int32((status >> 8) & 0xFF)
    }

    private func closeMaster() {
        if master >= 0 { _ = close(master); master = -1 }
    }

    private func monotonicNow() -> Double { ProcessInfo.processInfo.systemUptime }

    private func transcriptByteCount(of text: String) -> Int { text.utf8.count }

    // MARK: - Run to completion (the runner-shaped entry point)

    /**
     * Spawn and run to completion: pump the pty until the child exits or the
     * timeout, then reap and report.
     */
    public func run() -> RuneResult {
        let launch = start()
        if launch.status == .error { return launch }

        let deadline = monotonicNow() + (Double(Self.defaultTimeoutMs) / 1000.0)
        var timedOut = false
        var rawOutput = ""
        while !childFinished && !timedOut && abortError == nil {
            let remaining = deadline - monotonicNow()
            if remaining <= 0 { timedOut = true; break }
            var pfd = pollfd()
            pfd.fd = master
            pfd.events = 1
            let rc = poll(&pfd, 1, Int32((Swift.min(remaining, 0.2) * 1000).rounded()))
            if rc < 0 { break }
            if rc > 0 {
                var buf: [UInt8] = Array(repeating: 0, count: Self.readChunkBytes)
                let n = buf.withUnsafeMutableBufferPointer { read(master, $0.baseAddress!, Self.readChunkBytes) }
                if n <= 0 { break }
                let chunk = Data(bytes: buf[0..<Int(n)])
                let decoded = decoder.decode(chunk)
                if !decoded.isEmpty {
                    rawOutput += decoded
                    let clean = RuneTextSanitizer.stripANSI(from: decoded)
                    cleanTranscript += clean
                    transcriptText = rawOutput
                    transcriptBytes = transcriptByteCount(of: rawOutput)
                    lastOutputAt = monotonicNow()
                    promptDetected = RunePromptScanner.promptAtEnd(cleanTranscript)
                }
            }
        }

        if abortError == nil && timedOut {
            _ = kill(childPid, SIGKILL)
            _ = waitForChild()
            self.timedOut = true
            self.exitCode = 124
        } else if abortError == nil && !childFinished {
            let code = waitForChild()
            if let code { self.exitCode = code }
        }

        childFinished = true
        closeMaster()
        return .success([
            "command": command,
            "exit_code": Int(self.exitCode ?? 0),
            "clean_output": RuneTextSanitizer.stripANSI(from: rawOutput),
            "raw_output": rawOutput,
            "prompt_detected": promptDetected,
            "duration_ms": Int((monotonicNow() - startedAt) * 1000),
        ])
    }

    // MARK: - Send and settle

    /**
     * Send text to the session's child and settle the send: the reply reports
     * whether the child answered, matched a pattern, or the wait timed out.
     *
     * `Enter` is a carriage return written as its own delayed write; the
     * terminator is never settled before the CR, and a bare CR can be sent with
     * `noNewline`.
     */
    public func send(
        text: String,
        settleMs: Int? = nil,
        timeoutMs: Int? = nil,
        waitForRegex: String? = nil,
        noWait: Bool = false,
        noNewline: Bool = false
    ) -> RuneResult {
        guard started else { return .failure("Session has not been started.") }
        if childFinished { return .failure("session child has exited") }
        if pending != nil { return .failure("a send is already in flight on this session") }
        if pendingText { return .failure("previous input is still being delivered to the child") }

        let effectiveSettleMs = settleMs ?? Self.defaultSettleMs
        let effectiveTimeoutMs = timeoutMs ?? Self.defaultTimeoutMs
        let regex = Self.compileRegex(waitForRegex)
        if waitForRegex != nil && regex == nil { return .failure("Invalid --wait-for-regex value.") }

        let now = monotonicNow()
        let cursor = transcriptText.count
        let busyAtSend = childStillTalking(settleMs: effectiveSettleMs, now: now)
        pending = RunePendingSend(
            cursor: cursor,
            echo: text,
            now: now,
            settleMs: effectiveSettleMs,
            timeoutMs: effectiveTimeoutMs,
            regex: regex,
            busyAtSend: busyAtSend
        )

        writeToMaster(text)
        if noNewline {
            pendingText = false
        } else {
            pendingText = true
            submitAt = monotonicNow() + Self.submitDelay
        }

        if noWait {
            pending = nil
            return .success([
                "sent": true,
                "waited": false,
                "cursor": transcriptText.count,
                "busy_at_send": busyAtSend,
            ])
        }

        var submitted = !noNewline
        let deadline = monotonicNow() + (Double(effectiveTimeoutMs) / 1000.0)
        var outcome: RuneSendOutcome? = nil
        var deliveredSubmitThisTick = false
        while outcome == nil {
            let now = monotonicNow()
            if submitted, pendingText, let when = submitAt, now >= when {
                submitAt = nil
                writeToMaster("\r")
                pendingText = false
                submitted = true
                deliveredSubmitThisTick = true
            }
            var freshText = ""
            if !childFinished, monotonicNow() < deadline {
                var pfd = pollfd()
                pfd.fd = master
                pfd.events = 1
                let rc = poll(&pfd, 1, Int32((Swift.min(deadline - monotonicNow(), 0.2) * 1000).rounded()))
                if rc > 0 {
                    var buf: [UInt8] = Array(repeating: 0, count: Self.readChunkBytes)
                    let n = buf.withUnsafeMutableBufferPointer { read(master, $0.baseAddress!, Self.readChunkBytes) }
                    if n > 0 {
                        let chunk = Data(bytes: buf[0..<Int(n)])
                        let decoded = decoder.decode(chunk)
                        freshText = decoded
                        if !decoded.isEmpty {
                            rawTranscript += decoded
                            let clean = RuneTextSanitizer.stripANSI(from: decoded)
                            cleanTranscript += clean
                            transcriptText = rawTranscript
                            transcriptBytes = transcriptByteCount(of: rawTranscript)
                            lastOutputAt = monotonicNow()
                            promptDetected = RunePromptScanner.promptAtEnd(cleanTranscript)
                        }
                    } else if n <= 0 {
                        // The child closed the pty end without exec'ing (a refused
                        // chdir, a failed exec): the session is finished, so the
                        // in-flight send settles on the child exit - honestly
                        // failing the launch - rather than waiting on a child that
                        // is already gone.
                        let code = waitForChild()
                        childFinished = true
                        if let code { exitCode = code }
                    }
                }
            }
            // absorb every tick, including empty ones: the echo grace expiry is
            // itself a decision that has to be reached on quiet ticks, and a send
            // whose child went silent still reaches it there.
            if let activePending = pending { _ = activePending.absorb(fresh: freshText, now: monotonicNow()) }
            // While the terminator is still owed this tick's answer is not allowed
            // to settle or regex-match: the tick the CR goes out must not hand the
            // caller the pre-send screen.
            if !deliveredSubmitThisTick {
                outcome = pending?.outcome(now: monotonicNow(), childFinished: childFinished, submitted: submitted, lastOutputAt: lastOutputAt)
            }
            deliveredSubmitThisTick = false
        }

        let finalOutcome = outcome!
        let busyAtSendFinal = pending?.busyAtSend ?? busyAtSend
        pending = nil

        var reply: [String: Any] = [
            "sent": true,
            "waited": true,
            "output": sliceFromCursor(from: cursor),
            "cursor": transcriptText.count,
            "prompt_detected": promptDetected,
            "busy_at_send": busyAtSendFinal,
        ]
        reply["settled"] = finalOutcome.settled
        reply["matched"] = finalOutcome.matched
        reply["timed_out"] = finalOutcome.timedOut
        reply["child_exited"] = finalOutcome.childExited
        reply["regex_timed_out"] = finalOutcome.regexTimedOut
        return .success(reply)
    }

    private func writeToMaster(_ data: String) {
        if data.isEmpty { return }
        var buf = [UInt8](Data(data.utf8))
        let count = buf.count
        _ = buf.withUnsafeMutableBufferPointer { write(master, $0.baseAddress!, count) }
    }

    private func sliceFromCursor(from cursor: Int) -> String {
        let chars = Array(rawTranscript)
        guard cursor < chars.count else { return "" }
        var out = ""
        out.reserveCapacity(chars.count - cursor)
        for character in chars.dropFirst(cursor) { out.append(character) }
        return out
    }

    private func childStillTalking(settleMs: Int, now: Double) -> Bool {
        guard let lastOutputAt else { return false }
        return (now - lastOutputAt) < (Double(settleMs) / 1000.0)
    }

    private static func compileRegex(_ source: String?) -> NSRegularExpression? {
        guard let source, !source.isEmpty else { return nil }
        return try? NSRegularExpression(pattern: source)
    }

    // MARK: - Read access

    /// How long since the child last produced output, in milliseconds. `nil`
    /// before the first output.
    public var idleMs: Int? {
        guard let lastOutputAt else { return nil }
        return Int((monotonicNow() - lastOutputAt) * 1000.0.rounded())
    }

    /// Whether the child was still talking when the in-flight send landed, and
    /// is therefore within the settle window now.
    public var childBusy: Bool? {
        guard let idleMs = idleMs else { return nil }
        return idleMs < Self.defaultSettleMs
    }

    /// The screen the renderer maintains for the transcript so far.
    public func screen(rows: Int? = nil, columns: Int? = nil) -> String {
        RuneScreenRenderer.render(transcriptText, rows: rows, columns: columns)
    }

    // MARK: - Harness seam: conductor teardown

    /// Stop the session's child (the harness seam the conductor-facing backend
    /// drives): bounded teardown — signal the child's process group (SIGTERM, a
    /// short grace, SIGKILL), reap it with a bound, and close the PTY master — so
    /// a backend cleanup never leaks a wedged PTY child and never parks a
    /// conductor thread on a child that will not die. Idempotent for an
    /// already-finished session.
    public func stop() {
        stopping = true
        if childFinished { return }
        if master >= 0 { _ = close(master); master = -1 }
        _ = stopChildAndReap()
        childFinished = true
    }

    /// Bounded teardown reap: signal the child's process group first (the child
    /// was setsid'd at exec, so the group is its own pid), wait the short grace,
    /// SIGKILL the group, then reap with a bound — waitpid polled with a
    /// non-blocking flag under a deadline, in small sleeps. The blocking wait4
    /// the master-close-only teardown used does not return when the child
    /// survives the master close, which is what hung the runner's xctest
    /// process mid-suite; the stop now bounds its reap instead of parking.
    private func stopChildAndReap() -> Int32? {
        if childPid > 0 { _ = kill(-childPid, SIGTERM) }
        Thread.sleep(forTimeInterval: Self.stopGraceSeconds)
        if childPid > 0 { _ = kill(-childPid, SIGKILL) }
        var status: Int32 = 0
        let deadline = monotonicNow() + Self.stopReapTimeoutSeconds
        var reaped = false
        while !reaped {
            let rc = waitpid(childPid, &status, 1) // WNOHANG
            if rc == childPid { reaped = true; break }
            if rc < 0 { break }
            if monotonicNow() >= deadline { break }
            Thread.sleep(forTimeInterval: 0.005)
        }
        guard reaped else { return nil }
        let signaled = (status & 0x7F) != 0
        if signaled { return Int32(128 + Int((status >> 8) & 0x7F)) }
        return Int32((status >> 8) & 0xFF)
    }

    // MARK: - Helpers
}
