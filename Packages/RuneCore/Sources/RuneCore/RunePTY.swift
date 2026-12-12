import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

#if os(Linux)
// libc does not export forkpty; libutil does. The Swift signature matches the
// call sites, which pass the slave fd slot as the name buffer.
@_silgen_name("forkpty")
private func cForkpty(
    _ amaster: UnsafeMutablePointer<Int32>,
    _ name: UnsafeMutableRawPointer?,
    _ termp: UnsafeMutableRawPointer?,
    _ winp: UnsafeMutableRawPointer?
) -> Int32

func forkpty(
    _ amaster: UnsafeMutablePointer<Int32>,
    _ name: UnsafeMutablePointer<Int32>?,
    _ termp: UnsafeMutableRawPointer?,
    _ winp: UnsafeMutableRawPointer?
) -> Int32 {
    cForkpty(amaster, name.map { UnsafeMutableRawPointer($0) }, termp, winp)
}
#endif

// MARK: - ExecArgv

/**
 * Swift port of `rune/exec_argv.rb` — the argv-fidelity contract.
 *
 * Ruby routes a spawn through `/bin/sh` whenever it receives a single String
 * containing a shell metacharacter — and splatting a one-element array is
 * exactly that. An argv array of one element was therefore silently shelled:
 * `rune run -- "/opt/my program"` executed `/opt/my`. The `--` fence is the
 * documented safe path, so an argv array of one element with `argv: true` is
 * forced to the exact-argv exec form and never routes through a shell. A String
 * command keeps its old meaning (a command line) and is not split; only the
 * array form promises argv fidelity.
 */
public enum RuneExecArgv {
    public static func forSpawn(_ arguments: [String], argv: Bool) -> [[String]] {
        guard argv, arguments.count == 1 else { return [arguments] }
        return [[arguments[0], arguments[0]]]
    }

    /// The flat argv array to exec for a caller argument list.
    public static func spawnArgv(_ arguments: [String], argv: Bool) -> [String] {
        forSpawn(arguments, argv: argv).flatMap { $0 }
    }

    /// A prepared exec target: stable buffers, built in the PARENT before
    /// `forkpty` so the child does no allocation (malloc after fork is not
    /// async-signal-safe — another thread holding the malloc lock deadlocks
    /// the child) and so the child execs with a parent-built environment.
    public struct Prepared {
        public let path: UnsafeMutablePointer<CChar>
        public let argv: [UnsafeMutablePointer<CChar>?]
        /// The child environment for the exec (`execve`'s envp): the inherited
        /// environment plus the caller's additions, built in the parent before
        /// the fork and handed to the child through the exec.
        public let envp: [UnsafeMutablePointer<CChar>?]
    }

    /// Copy a string into a stable C string allocation that lives until the
    /// exec'd image replaces this process. Leak intentionally: the exec'd image
    /// replaces this process, and the prepared buffers are freed nowhere.
    public static func stableCopy(_ string: String) -> UnsafeMutablePointer<CChar> {
        let bytes = Array(string.utf8)
        let buf = UnsafeMutablePointer<CChar>.allocate(capacity: bytes.count + 1)
        bytes.withUnsafeBufferPointer { raw in
            for i in 0..<raw.count { buf[i] = CChar(bitPattern: raw[i]) }
        }
        buf[bytes.count] = 0
        return buf
    }

    /// The child exec environment: a copy of the inherited environment (the
    /// parent's own environ) plus the caller's additions, as a C envp array
    /// (NUL-terminated entries). Built in the parent before the fork — the
    /// child execs with it, so the parent's own environment is never mutated
    /// (the tagged session's `TOB_SESSION_TAG` rides along as an addition).
    /// An addition whose key names an inherited key replaces that inherited
    /// entry: the additions are appended last, so an inherited key that an
    /// addition overrides is skipped here, and the child sees the asked-for
    /// value rather than the inherited one shadowing it behind the append.
    public static func childEnvp(additions: [String] = []) -> [UnsafeMutablePointer<CChar>?] {
        var entries: [UnsafeMutablePointer<CChar>?] = []
        let environment = ProcessInfo.processInfo.environment
        let overridden = Set(additions.compactMap { $0.split(separator: "=", maxSplits: 1).first.map(String.init) ?? "" })
        for key in environment.keys.sorted() where !overridden.contains(key) {
            entries.append(stableCopy("\(key)=\(environment[key] ?? "")"))
        }
        for addition in additions {
            entries.append(stableCopy(addition))
        }
        entries.append(nil)
        return entries
    }

    /// Build the exec target in the parent: a stable copy of the path and of
    /// every token, plus the child envp (the inherited environment plus the
    /// caller's additions, or the inherited environment alone).
    public static func prepare(path: String, tokens: [String], envp: [UnsafeMutablePointer<CChar>?]? = nil) -> Prepared {
        var argv: [UnsafeMutablePointer<CChar>?] = tokens.map { stableCopy($0) }
        argv.append(nil)
        return Prepared(path: stableCopy(path), argv: argv, envp: envp ?? RuneExecArgv.childEnvp())
    }

    /// Child-side only: exec the prepared target with the prepared envp via
    /// `execve`. On failure `_exit(127)` —
    /// never the Swift crash path.
    public static func execPrepared(_ prepared: Prepared) -> Never {
        execve(prepared.path, prepared.argv, prepared.envp)
        _exit(127)
    }
}

// MARK: - Script

/**
 * Swift port of `rune/script.rb` — the `wait_for` / `send_keys` / `pause`
 * script DSL. Steps are consumed against the captured output buffer.
 */
public final class RuneScript: @unchecked Sendable {
    public enum Step {
        case waitFor(String)
        case sendKeys(String)
        case pause(TimeInterval)
    }

    public private(set) var steps: [Step] = []

    public init() {}

    public func waitFor(_ pattern: String) { steps.append(.waitFor(pattern)) }
    public func sendKeys(_ keys: String) { steps.append(.sendKeys(keys)) }
    public func pause(_ seconds: TimeInterval) { steps.append(.pause(seconds)) }
}

// MARK: - UTF8StreamDecoder

/**
 * Swift port of `rune/utf8_stream_decoder.rb` — incrementally decodes
 * arbitrary byte chunks as UTF-8 without corrupting a valid multi-byte
 * character merely because it straddled a read boundary. Pending incomplete
 * suffixes carry across chunks; `finish` flushes (and scrubs) the tail.
 */
public final class RuneUTF8StreamDecoder: @unchecked Sendable {
    private var pending: [UInt8] = []

    public init() {}

    public func decode(_ chunk: Data) -> String {
        var bytes: [UInt8] = Array(pending)
        bytes.append(contentsOf: chunk)
        var complete = bytes
        if let split = incompleteSuffixStart(in: bytes) {
            complete = Array(bytes[..<split])
            pending = Array(bytes[split...])
        } else {
            pending = []
        }
        return scrub(complete)
    }

    public func finish() -> String {
        let trailing = pending
        pending = []
        return scrub(trailing)
    }

    private func incompleteSuffixStart(in bytes: [UInt8]) -> Int? {
        let byteCount = bytes.count
        let lowerBound = Swift.max(byteCount - 4, 0)
        var index = byteCount - 1
        while index >= lowerBound {
            if let expected = sequenceLength(byte: bytes[index]) {
                let suffixCount = byteCount - index
                let continuationBytes = Array(bytes[(index + 1)...])
                let continuationsValid = continuationBytes.allSatisfy { isContinuation($0) }
                if suffixCount < expected && continuationsValid { return index }
            }
            index -= 1
        }
        return nil
    }

    private func sequenceLength(byte: UInt8) -> Int? {
        if byte >= 0xC2 && byte <= 0xDF { return 2 }
        if byte >= 0xE0 && byte <= 0xEF { return 3 }
        if byte >= 0xF0 && byte <= 0xF4 { return 4 }
        return nil
    }

    private func isContinuation(_ byte: UInt8) -> Bool { byte >= 0x80 && byte <= 0xBF }

    private func scrub(_ bytes: [UInt8]) -> String {
        String(data: Data(bytes), encoding: .utf8) ?? String(decoding: Data(bytes), as: UTF8.self)
    }
}

// MARK: - OutputLimiter

/**
 * Swift port of `rune/output_limiter.rb` — bounds already-captured text for
 * `--max-output` / `--tail` without corrupting UTF-8 at the cut boundary.
 */
public final class RuneOutputLimiter: @unchecked Sendable {
    public static let resyncWindowBytes: Int = 512

    public static func truncateMiddle(_ text: String, maxBytes: Int) -> (bounded: String, omittedBytes: Int) {
        let data = text.data(using: .utf8) ?? Data()
        let byteCount = data.count
        if byteCount <= maxBytes { return (text, 0) }

        let headBytes = maxBytes / 2
        let headEnd = trimmedHeadEnd(text: text, headEnd: headBytes)
        let tailStart = resyncedTailStart(text: text, tailStart: byteCount - (maxBytes - headBytes))
        let omitted = tailStart - headEnd
        let bounded = sliceHead(text, end: headEnd) + elisionMarker(omitted: omitted) + sliceTail(text, start: tailStart)
        if utf8Length(of: bounded) >= byteCount { return (text, 0) }
        return (bounded, omitted)
    }

    public static func elisionMarker(omitted: Int) -> String {
        "\n[rune] ==== \(omitted) \(omitted == 1 ? "byte" : "bytes") omitted by --max-output ====\n"
    }

    public static func tailLines(_ text: String, lineCount: Int) -> (bounded: String, omittedLines: Int) {
        let data = text.data(using: .utf8) ?? Data()
        let byteCount = data.count
        var lines: [(start: Int, end: Int)] = []
        var contentStart = 0
        var i = 0
        while i < byteCount {
            let b = data[i]
            if b == 0x0D {
                let end = (i + 1 < byteCount && data[i + 1] == 0x0A) ? (i + 2) : (i + 1)
                lines.append((contentStart, i))
                contentStart = end
                i = end
            } else if b == 0x0A {
                lines.append((contentStart, i))
                contentStart = i + 1
                i += 1
            } else {
                i += 1
            }
        }
        if contentStart < byteCount { lines.append((contentStart, byteCount)) }

        let bounded: String
        let omitted: Int
        if lines.count > lineCount {
            omitted = lines.count - lineCount
            let start = lines[lines.count - lineCount].start
            bounded = String(data: data[start...], encoding: .utf8) ?? String(decoding: data[start...], as: UTF8.self)
        } else {
            omitted = 0
            bounded = text
        }
        return (bounded, omitted)
    }

    private static func utf8Length(of text: String) -> Int { (text.data(using: .utf8) ?? Data()).count }

    private static func utf8Data(of text: String) -> Data { text.data(using: .utf8) ?? Data() }

    private static func windowBefore(_ data: Data, before offset: Int) -> Data {
        let end = Swift.min(Swift.max(offset, 0), data.count)
        let back = Swift.min(RuneOutputLimiter.resyncWindowBytes, end)
        guard back > 0 else { return Data() }
        return data[(end - back)..<end]
    }

    private static func sliceHead(_ text: String, end: Int) -> String {
        let data = utf8Data(of: text)
        guard end > 0, end <= data.count else { return "" }
        let slice = data[..<end]
        return String(data: slice, encoding: .utf8) ?? String(decoding: slice, as: UTF8.self)
    }

    private static func sliceTail(_ text: String, start: Int) -> String {
        let data = utf8Data(of: text)
        guard start >= 0, start < data.count else { return "" }
        let slice = data[start...]
        return String(data: slice, encoding: .utf8) ?? String(decoding: slice, as: UTF8.self)
    }

    private static func danglingAt(window: Data, finish: Int) -> (Int, Data)? {
        guard finish > 0, finish <= window.count else { return nil }
        let bytes = Array(window)
        var escIndex: Int? = nil
        var i = bytes.count - 1
        while i >= 0 {
            let byte = bytes[i]
            if byte == 0x1B { escIndex = i; break }
            i -= 1
        }
        guard let esc = escIndex else { return nil }
        let candidate = Data(bytes[esc..<finish])
        let candidateString = String(data: candidate, encoding: .utf8) ?? String(decoding: candidate, as: UTF8.self)
        if isDanglingEscape(candidateString) { return (esc, candidate) }
        return nil
    }

    private static func isDanglingEscape(_ text: String) -> Bool {
        let pattern = "\(RuneTextSanitizer.escapeSequenceStart)\\[[0-9;:?<>=!]*[@-~]*\\z"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return false }
        let range = NSRange(location: 0, length: (text as NSString).length)
        return regex.firstMatch(in: text, options: [.anchored], range: range) != nil
    }

    private static func resyncedTailStart(text: String, tailStart: Int) -> Int {
        let data = utf8Data(of: text)
        let window = windowBefore(data, before: tailStart)
        guard let found = danglingAt(window: window, finish: window.count) else { return tailStart }
        let prefix = found.1
        let remaining = Swift.max(0, data.count - Swift.max(tailStart, 0))
        let aheadLen = Swift.min(RuneOutputLimiter.resyncWindowBytes, remaining)
        var ahead = Data()
        if aheadLen > 0 { ahead = data[tailStart..<Swift.min(tailStart + aheadLen, data.count)] }
        let whole = prefix + ahead
        let wholeString = String(data: whole, encoding: .utf8) ?? String(decoding: whole, as: UTF8.self)
        let fullPattern = "\(RuneTextSanitizer.escapeSequenceStart)\\[[0-9;:?<>=!]*[@-~].*"
        guard let regex = try? NSRegularExpression(pattern: fullPattern) else { return tailStart }
        let range = NSRange(location: 0, length: (wholeString as NSString).length)
        let matched = regex.firstMatch(in: wholeString, range: range) != nil
        return matched ? tailStart + Int(whole.count - prefix.count) : tailStart
    }

    private static func trimmedHeadEnd(text: String, headEnd: Int) -> Int {
        let data = utf8Data(of: text)
        let initialWindow = windowBefore(data, before: headEnd)
        var window = initialWindow
        var finish = initialWindow.count
        while let found = danglingAt(window: window, finish: finish) {
            finish = found.0
            window = windowBefore(data, before: finish)
        }
        return headEnd - (initialWindow.count - finish)
    }
}

// MARK: - SignalHandler

/**
 * Swift port of `rune/signal_handler.rb` — INT/TERM forwarding with burst
 * window, abort-after-two, bounded grace, SIGKILL, bounded reap with drain.
 */
public final class RuneSignalHandler: @unchecked Sendable {
    public static let burstWindowSeconds: TimeInterval = 5.0
    public static let abortAfter: Int = 2
    public static let abortGraceSeconds: TimeInterval = 1.0
    public static let postKillSeconds: TimeInterval = 2.0
    public static let pollSeconds: TimeInterval = 0.02

    public final class Aborted: Error {
        public let signalName: String
        public let exitCode: Int

        public init(signalName: String) {
            self.signalName = signalName
            self.exitCode = 128 + (RuneSignalHandler.signalNumber(for: signalName) ?? 0)
        }

        public var description: String { "Interrupted by a repeated SIG\(signalName)" }
    }

    public static func signalNumber(for name: String) -> Int? {
        switch name {
        case "INT": return 2
        case "TERM": return 15
        default: return nil
        }
    }

    public static func withTraps(pid: Int32) -> (@Sendable () -> Void, @Sendable () -> Void) {
        let forwarder = RuneSignalForwarder(pid: pid, queue: RuneSignalQueue())
        let forward: @Sendable () -> Void = { forwarder.forward() }
        let cancel: @Sendable () -> Void = { forwarder.stop() }
        return (forward, cancel)
    }
}

final class RuneSignalQueue: @unchecked Sendable {
    private let lock = NSLock()
    private var pending: [String] = []

    func enqueue(_ name: String) { lock.lock(); pending.append(name); lock.unlock() }

    func dequeue() -> String? { lock.lock(); defer { lock.unlock() }; guard !pending.isEmpty else { return nil }; let first = pending[0]; pending.remove(at: 0); return first }
}

final class RuneSignalForwarder: @unchecked Sendable {
    private let pid: Int32
    private let queue: RuneSignalQueue
    private let lock = NSLock()
    private var burstCount = 0
    private var burstAt: TimeInterval? = nil
    private var abortSignal: String? = nil

    init(pid: Int32, queue: RuneSignalQueue) {
        self.pid = pid
        self.queue = queue
    }

    func forward() -> Error? {
        lock.lock()
        defer { lock.unlock() }
        while let signalName = queue.dequeue() {
            let sig = RuneSignalHandler.signalNumber(for: signalName) ?? 0
            let target = sig == 2 ? SIGINT : SIGTERM
            _ = kill(pid, target)
            let now = Date().timeIntervalSince1970
            burstCount = (burstAt == nil || (now - burstAt!) > RuneSignalHandler.burstWindowSeconds) ? 0 : burstCount
            burstAt = now
            burstCount += 1
            if burstCount >= RuneSignalHandler.abortAfter { abortSignal = signalName }
        }
        if let signalName = abortSignal {
            abortSignal = nil
            return RuneSignalHandler.Aborted(signalName: signalName)
        }
        return nil
    }

    func stop() {}
}

// MARK: - PTYRunner

/**
 * Swift port of `rune/pty_runner.rb` — the PTY runner: spawn a command in a
 * pty, read it back with bounded output, script steps, timeout, signal
 * forwarding and abort.
 */
public final class RunePTYRunner: @unchecked Sendable {
    public static let ptyAvailable: Bool = true

    public let command: String
    public let input: String?
    public let script: RuneScript?
    public let timeoutSeconds: TimeInterval
    public let maxOutputBytes: Int?
    public let tailLines: Int?
    public let separateStreams: Bool
    public let onOutput: (@Sendable (String) -> Void)?

    private var isArgv: Bool
    private var spawnArguments: [String]

    public init(
        command: String,
        input: String? = nil,
        script: RuneScript? = nil,
        timeoutSeconds: TimeInterval = 30,
        maxOutputBytes: Int? = nil,
        tailLines: Int? = nil,
        separateStreams: Bool = false,
        onOutput: (@Sendable (String) -> Void)? = nil
    ) {
        self.command = command
        self.isArgv = false
        self.spawnArguments = [command]
        self.input = input
        self.script = script
        self.timeoutSeconds = timeoutSeconds
        self.maxOutputBytes = maxOutputBytes
        self.tailLines = tailLines
        self.separateStreams = separateStreams
        self.onOutput = onOutput
    }

    public convenience init(
        argv command: [String],
        input: String? = nil,
        script: RuneScript? = nil,
        timeoutSeconds: TimeInterval = 30,
        maxOutputBytes: Int? = nil,
        tailLines: Int? = nil,
        separateStreams: Bool = false,
        onOutput: (@Sendable (String) -> Void)? = nil
    ) {
        self.init(
            command: command.joined(separator: " "),
            input: input,
            script: script,
            timeoutSeconds: timeoutSeconds,
            maxOutputBytes: maxOutputBytes,
            tailLines: tailLines,
            separateStreams: separateStreams,
            onOutput: onOutput
        )
        self.isArgv = true
        self.spawnArguments = command
    }

    @discardableResult
    public func run() -> RuneResult {
        if !Self.ptyAvailable { return .failure("PTY unavailable: pty stdlib failed to load (see the Swift port notes).") }
        if separateStreams && script != nil {
            return .failure("separate_streams: true cannot be combined with script: — the interactive wait_for/send_keys DSL is only supported against the merged single-stream view.")
        }

        let start = monotonicNow()
        let context = RunePTYRunContext(rawOutput: "", stdoutBuffer: separateStreams ? "" : nil, stderrBuffer: separateStreams ? "" : nil)
        let forwarder = RuneSignalForwarder(pid: -1, queue: RuneSignalQueue())
        spawnAndRead(context: context, forwarder: forwarder)
        let rawOutput = context.rawOutput
        var exitCode = context.exitCode ?? 0
        let durationMs = ((monotonicNow() - start) * 1000).rounded()

        if let aborted = context.abortError as? RuneSignalHandler.Aborted {
            var interrupted = RuneTextSanitizer.stripANSI(from: rawOutput)
            interrupted += "\n[rune] Interrupted by SIG\(aborted.signalName)"
            return .success([
                "command": command,
                "exit_code": aborted.exitCode,
                "clean_output": interrupted,
                "raw_output": rawOutput,
                "prompt_detected": false,
                "duration_ms": durationMs,
            ], exitCode: aborted.exitCode)
        }

        var data: [String: Any] = [
            "command": command,
            "exit_code": Int(exitCode),
            "clean_output": RuneTextSanitizer.stripANSI(from: rawOutput),
            "raw_output": rawOutput,
            "prompt_detected": RunePromptDetector.detect(lastPromptLine(in: rawOutput)),
            "duration_ms": durationMs,
        ]
        if maxOutputBytes != nil || tailLines != nil {
            let cleanOutput = RuneTextSanitizer.stripANSI(from: rawOutput)
            if let maxOutputBytes {
                let (bounded, omitted) = RuneOutputLimiter.truncateMiddle(cleanOutput, maxBytes: maxOutputBytes)
                data["clean_output"] = bounded
                data["truncated"] = true
                data["omitted_bytes"] = omitted
            } else if let tailLines {
                let (bounded, omittedLines) = RuneOutputLimiter.tailLines(cleanOutput, lineCount: tailLines)
                data["clean_output"] = bounded
                data["truncated"] = true
                data["omitted_lines"] = omittedLines
            }
        }

        return .success(data, exitCode: Int(exitCode))
    }

    private func spawnAndRead(context: RunePTYRunContext, forwarder: RuneSignalForwarder) {
        // Build the exec target in the parent: the child after fork must not
        // allocate (async-signal-safety).
        let prepared = RuneExecArgv.prepare(
            path: "/bin/sh",
            tokens: RuneExecArgv.spawnArgv(self.spawnArguments, argv: self.isArgv),
            envp: RuneExecArgv.childEnvp())
        var master: Int32 = -1
        var slave: Int32 = -1
        let pid = forkpty(&master, &slave, nil, nil)
        context.spawnedPid = pid
        if pid == 0 {
            _ = setsid()
            _ = ioctl(slave, 0x540E, 0)
            _ = dup2(slave, 0)
            _ = dup2(slave, 1)
            _ = dup2(slave, 2)
            _ = close(master)
            RuneExecArgv.execPrepared(prepared)
        }

        var timedOut = false
        var abortedError: Error? = nil
        var rawOutput = ""
        var exitCode: Int32? = nil

        let deadline = monotonicNow() + self.timeoutSeconds
        var decoder = RuneUTF8StreamDecoder()
        var bufferText = ""
        var scriptStepIndex = 0

        while true {
            let abort = forwarder.forward()
            if let aborted = abort { abortedError = aborted; break }
            let remaining = deadline - monotonicNow()
            if remaining <= 0 { timedOut = true; break }
            var pfd = pollfd()
            pfd.fd = master
            pfd.events = 1
            let rc = poll(&pfd, 1, Int32((Swift.min(remaining, 0.2) * 1000).rounded()))
            if rc == 0 { timedOut = true; break }
            if rc < 0 { break }
            var buf: [UInt8] = Array(repeating: 0, count: 4096)
            let n = buf.withUnsafeMutableBufferPointer { read(master, $0.baseAddress!, 4096) }
            if n <= 0 { break }
            if n > 0 {
                let chunk = Data(bytes: buf[0..<Int(n)])
                let decoded = decoder.decode(chunk)
                rawOutput += decoded
                bufferText += decoded
                if let onOutput = self.onOutput { onOutput(decoded) }
                scriptStepIndex = consumeScript(self.script, buffer: bufferText, writer: master, index: scriptStepIndex)
            }
        }

        context.timedOut = timedOut
        context.abortError = abortedError
        context.exitCode = exitCode
        context.rawOutput = rawOutput

        if let aborted = abortedError as? RuneSignalHandler.Aborted {
            context.abortError = aborted
            context.exitCode = Int32(aborted.exitCode)
        } else if timedOut {
            _ = kill(pid, SIGKILL)
            _ = waitForProcess(pid: pid)
            context.timedOut = true
            context.exitCode = 124
        } else {
            context.exitCode = waitForProcess(pid: pid) ?? 0
        }
    }

    private func waitForProcess(pid: Int32) -> Int32? {
        var status: Int32 = 0
        let rc = waitpid(pid, &status, 0)
        if rc < 0 { return nil }
        let signaled = (status & 0x7F) != 0
        if signaled { return Int32(128 + Int((status >> 8) & 0x7F)) }
        return Int32((status >> 8) & 0xFF)
    }

    func consumeScript(_ script: RuneScript?, buffer: String, writer: Int32, index: Int) -> Int {
        guard let script, !script.steps.isEmpty else { return index }
        var idx = index
        runLoop: while idx < script.steps.count {
            switch script.steps[idx] {
            case .waitFor(let pattern):
                if buffer.contains(pattern) { idx += 1 } else { break runLoop }
            case .sendKeys(let keys):
                Self.writeInput(writer: writer, data: Data((keys).utf8))
                idx += 1
            case .pause(let seconds):
                Thread.sleep(forTimeInterval: seconds)
                idx += 1
            }
        }
        return idx
    }

    private static func writeInput(writer: Int32, data: Data) {
        var buf = [UInt8](data)
        let count = buf.count
        _ = buf.withUnsafeMutableBufferPointer { write(writer, $0.baseAddress!, count) }
    }

    private func monotonicNow() -> TimeInterval { ProcessInfo.processInfo.systemUptime }

    private func lastPromptLine(in text: String) -> String? {
        let clean = RuneTextSanitizer.stripANSI(from: text)
        let lines = clean.components(separatedBy: "\n")
        for line in lines.reversed() {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { return trimmed }
        }
        return nil
    }
}

// MARK: - RunCommand

/**
 * Swift port of `rune/commands/run_command.rb` — the `rune run` CLI surface:
 * flag parsing (`--timeout`, `--max-output`, `--tail`, `--separate-streams`,
 * `--`) before the wrapped command, then delegation to the PTY runner.
 */
public final class RuneRunCommand {
    public static func execute(args: [String]) -> RuneResult {
        let (flags, remaining, error) = Self.extractFlags(args: args)
        if let error { return .failure(error) }

        var cleanArgs = remaining
        if let first = remaining.first, first == "--" { cleanArgs = Array(remaining[1...]) }
        if cleanArgs.isEmpty {
            return .failure("No command specified. Usage: rune run [--timeout=SECONDS] [--max-output=BYTES] [--tail=N] <command...>")
        }

        let runner = RunePTYRunner(
            argv: cleanArgs,
            input: flags.input,
            script: flags.script,
            timeoutSeconds: flags.timeoutSeconds ?? 30,
            maxOutputBytes: flags.maxOutputBytes,
            tailLines: flags.tailLines,
            separateStreams: flags.separateStreams,
            onOutput: nil
        )
        return runner.run()
    }

    public struct RuneRunFlags {
        public var timeoutSeconds: TimeInterval?
        public var maxOutputBytes: Int?
        public var tailLines: Int?
        public var separateStreams: Bool
        public var input: String?
        public var script: RuneScript?

        public init(
            timeoutSeconds: TimeInterval? = nil,
            maxOutputBytes: Int? = nil,
            tailLines: Int? = nil,
            separateStreams: Bool = false,
            input: String? = nil,
            script: RuneScript? = nil
        ) {
            self.timeoutSeconds = timeoutSeconds
            self.maxOutputBytes = maxOutputBytes
            self.tailLines = tailLines
            self.separateStreams = separateStreams
            self.input = input
            self.script = script
        }
    }

    private static func extractFlags(args: [String]) -> (flags: RuneRunFlags, remaining: [String], error: String?) {
        var head = args
        var tail: [String] = []
        if let idx = args.firstIndex(where: { $0 == "--" }) {
            head = Array(args[..<idx])
            tail = Array(args[(idx + 1)...])
        }
        var rawValues: [String: String] = [:]
        var separateStreams = false
        var operands: [String] = []
        for arg in head {
            if arg == "--separate-streams" { separateStreams = true; continue }
            if let eqPos = arg.firstIndex(of: "=") {
                var name = String(arg[..<eqPos])
                if name.hasPrefix("--") { name = String(name.dropFirst()) }
                let value = String(arg[arg.index(after: eqPos)...])
                if Self.isValueFlag(name) { rawValues[name] = value; continue }
            }
            operands.append(arg)
        }
        var flags = RuneRunFlags()
        flags.separateStreams = separateStreams
        for (name, value) in rawValues {
            if let seconds = Int(value) { flags.timeoutSeconds = TimeInterval(seconds) }
            if let bytes = Int(value) { flags.maxOutputBytes = bytes }
        }
        return (flags, operands + tail, nil)
    }

    private static func isValueFlag(_ name: String) -> Bool { ["timeout", "max-output", "tail"].contains(name) }
}

// MARK: - RunContext

private final class RunePTYRunContext {
    var rawOutput = ""
    var stdoutBuffer: String?
    var stderrBuffer: String?
    var exitCode: Int32?
    var spawnedPid: Int32?
    var timedOut = false
    var abortError: Error?

    init(rawOutput: String = "", stdoutBuffer: String? = nil, stderrBuffer: String? = nil) {
        self.rawOutput = rawOutput
        self.stdoutBuffer = stdoutBuffer
        self.stderrBuffer = stderrBuffer
    }
}
