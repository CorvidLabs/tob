import XCTest
@testable import TobKit

/// File scope so it can be used as a C signal handler (no `self` capture).
private nonisolated(unsafe) var signalWatchMarkerRan = false
private func signalWatchMarker(_ signum: Int32) { signalWatchMarkerRan = true }

final class ShellStreamingTests: XCTestCase {
    /// REQ-core-14: a child producing 200 KB must complete (the measured 64 KB
    /// pipe-buffer hang). The child writes 200 KB to stdout, then 100 KB to stderr.
    func testLargeOutputCompletes() throws {
        let result = try Shell.run(
            "/bin/sh",
            arguments: ["-c", "yes 'x' | head -c 200000; yes 'y' | head -c 100000 >&2"]
        )
        XCTAssertEqual(result.exitCode, 0)
        XCTAssertEqual(result.standardOutput.count, 200_000)
        XCTAssertEqual(result.standardError.count, 100_000)
    }

    /// A timeout bounds the wait: an endless child is terminated and the call throws.
    func testTimeoutTerminatesChild() throws {
        XCTAssertThrowsError(try Shell.run(
            "/bin/sh",
            arguments: ["-c", "sleep 30"],
            timeout: 2
        )) { error in
            guard case ShellError.timedOut(let executable, let seconds) = error else {
                return XCTFail("expected .timedOut, got \(error)")
            }
            XCTAssertEqual(seconds, 2)
            XCTAssertTrue(executable.hasSuffix("sh"))
        }
    }

    /// Existing collect-then-return semantics: normal small-output runs are unchanged.
    func testSmallOutputStillWorks() throws {
        let result = try Shell.run("/bin/echo", arguments: ["hello"])
        XCTAssertEqual(result.exitCode, 0)
        XCTAssertEqual(result.standardOutput, "hello\n")
    }

    // MARK: - runForwardingSignals (REQ-core-26)

    /// Wait until `url` contains `text`, or give up.
    private func fileContains(_ url: URL, text: String, within seconds: TimeInterval = 15) throws -> Bool {
        let limit = Date().addingTimeInterval(seconds)
        while Date() < limit {
            if let content = try? String(contentsOf: url, encoding: .utf8), content.contains(text) {
                return true
            }
            Thread.sleep(forTimeInterval: 0.05)
        }
        return false
    }

    /// REQ-core-26: a SIGTERM to the command process is forwarded to the child
    /// (the child records it and exits 128+signum); the helper returns the
    /// finished process so the caller can map the exit. Real signal, fake child.
    func testForwardedSigtermReachesTheChild() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("tob-signal-term-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let ready = dir.appendingPathComponent("ready")
        let got = dir.appendingPathComponent("got")
        // The classic sh pattern: `wait` is interrupted by trapped signals,
        // so the child records the signal promptly instead of after sleep(30).
        // The loop is bounded so a broken forward leaves no orphaned child.
        let script = "trap 'echo sigterm > \(got.path); exit 143' TERM; echo ok > \(ready.path); i=0; while :; do i=$((i+1)); [ $i -ge 60 ] && exit 124; sleep 1 & wait; done"

        // Safety net for the gap before the helper arms its own handlers:
        // a stray signal must not take down the whole test process.
        var savedTerm = sigaction()
        sigaction(SIGTERM, nil, &savedTerm)
        signal(SIGTERM, { _ in })
        defer { sigaction(SIGTERM, &savedTerm, nil) }

        var run: Shell.ForwardedRun?
        let done = DispatchSemaphore(value: 0)
        DispatchQueue.global().async {
            run = try? Shell.runForwardingSignals(executable: "/bin/sh", arguments: ["-c", script])
            done.signal()
        }
        XCTAssertTrue(try fileContains(ready, text: "ok"), "the fake child must start and record its ready marker")
        kill(getpid(), SIGTERM) // a real signal to this process; the handler forwards it
        XCTAssertEqual(done.wait(timeout: .now() + 30), .success, "the helper must return once the child dies from the forwarded signal")
        let result = try XCTUnwrap(run)
        // The child's trap turns the signal into a normal exit 128+signum;
        // the recorded signum and the marker are the forwarding evidence.
        XCTAssertEqual(result.process.terminationStatus, 143, "the child's trap exits 128+SIGTERM")
        XCTAssertEqual(result.forwardedSignum, SIGTERM)
        let recorded = (try? String(contentsOf: got, encoding: .utf8)) ?? ""
        XCTAssertTrue(recorded.contains("sigterm"), "the child must have observed SIGTERM, recorded: \(recorded)")
    }

    /// REQ-core-26: SIGINT is forwarded the same way (the caller maps it to 130).
    func testForwardedSigintReachesTheChild() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("tob-signal-int-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let ready = dir.appendingPathComponent("ready")
        let got = dir.appendingPathComponent("got")
        let script = "trap 'echo sigint > \(got.path); exit 130' INT; echo ok > \(ready.path); i=0; while :; do i=$((i+1)); [ $i -ge 60 ] && exit 124; sleep 1 & wait; done"

        var savedInt = sigaction()
        sigaction(SIGINT, nil, &savedInt)
        signal(SIGINT, { _ in })
        defer { sigaction(SIGINT, &savedInt, nil) }

        var run: Shell.ForwardedRun?
        let done = DispatchSemaphore(value: 0)
        DispatchQueue.global().async {
            run = try? Shell.runForwardingSignals(executable: "/bin/sh", arguments: ["-c", script])
            done.signal()
        }
        XCTAssertTrue(try fileContains(ready, text: "ok"), "the fake child must start and record its ready marker")
        kill(getpid(), SIGINT)
        XCTAssertEqual(done.wait(timeout: .now() + 30), .success, "the helper must return once the child dies from the forwarded signal")
        let result = try XCTUnwrap(run)
        XCTAssertEqual(result.process.terminationStatus, 130, "the child's trap exits 128+SIGINT")
        XCTAssertEqual(result.forwardedSignum, SIGINT)
        let recorded = (try? String(contentsOf: got, encoding: .utf8)) ?? ""
        XCTAssertTrue(recorded.contains("sigint"), "the child must have observed SIGINT, recorded: \(recorded)")
    }

    /// Old input: a child that exits on its own keeps its own status, and no
    /// signal was forwarded.
    func testForwardingSignalsLeavesNormalExitUnchanged() throws {
        let run = try Shell.runForwardingSignals(executable: "/bin/sh", arguments: ["-c", "exit 3"])
        XCTAssertEqual(run.process.terminationReason, .exit)
        XCTAssertEqual(run.process.terminationStatus, 3)
        XCTAssertEqual(run.forwardedSignum, 0)
    }

    /// REQ-core-27: while armed, SIGTERM is recorded (first wins) and a later SIGINT does
    /// not overwrite it; disarming restores the previous disposition. Real signals to the
    /// test process; a marker handler stands in for "the previous disposition" so the restore
    /// is observable.
    func testSignalWatchRecordsTheFirstSignumAndRestoresDispositions() throws {
        // Save the current disposition so the test leaves the process as it found it.
        var saved = sigaction()
        sigaction(SIGTERM, nil, &saved)
        defer { sigaction(SIGTERM, &saved, nil) }
        // Install a marker handler as "the previous disposition" the watch must restore
        // (installed with signal(), the same API the production code installs with).
        signal(SIGTERM, signalWatchMarker)
        signalWatchMarkerRan = false

        let token = SignalWatch.arm()
        defer { token.disarm() }

        // A real SIGTERM to the test process; the armed handler records it.
        kill(getpid(), SIGTERM)
        XCTAssertEqual(token.current(), SIGTERM, "the armed watch must record the first signum")

        // A later SIGINT must not overwrite the first signum.
        kill(getpid(), SIGINT)
        XCTAssertEqual(token.current(), SIGTERM, "a later signal must not overwrite the first")

        // Disarm restores the previous disposition: the marker handler runs on the next SIGTERM,
        // and the watch no longer records it.
        token.disarm()
        signalWatchMarkerRan = false
        kill(getpid(), SIGTERM)
        XCTAssertTrue(signalWatchMarkerRan, "disarm must restore the previous disposition")
        XCTAssertEqual(token.current(), 0, "a disarmed watch must not record signals")
    }

    /// REQ-core-27 exit convention: a child's signal-caused exit maps to 128+signum whether the
    /// child mapped it itself (128+signum) or the signal landed in its startup window (the raw
    /// signum); unrelated statuses and an unrecorded signal keep the caller's own handling.
    func testSignalExitCodeForSignalledChild() {
        XCTAssertEqual(SignalWatch.exitCodeForSignalledChild(status: 143, signum: SIGTERM), 143)
        XCTAssertEqual(SignalWatch.exitCodeForSignalledChild(status: 15, signum: SIGTERM), 143)
        XCTAssertEqual(SignalWatch.exitCodeForSignalledChild(status: 130, signum: SIGINT), 130)
        XCTAssertEqual(SignalWatch.exitCodeForSignalledChild(status: 2, signum: SIGINT), 130)
        XCTAssertEqual(SignalWatch.exitCodeForSignalledChild(status: 3, signum: SIGTERM), nil, "an unrelated status is not the signal's")
        XCTAssertEqual(SignalWatch.exitCodeForSignalledChild(status: 143, signum: 0), nil, "no recorded signal")
    }

    /// The signal names for the plain failure line.
    func testSignalNames() {
        XCTAssertEqual(Shell.signalName(SIGTERM), "SIGTERM")
        XCTAssertEqual(Shell.signalName(SIGINT), "SIGINT")
    }
}
