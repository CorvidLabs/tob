import XCTest
@testable import TobKit
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// The raw reap that replaced Foundation's `waitUntilExit` in the product's
/// child waits (`Shell.run`, `ComfyUIImage.runLocalSubprocess`): it must map
/// the wait status to an exit code, return instead of parking on the child,
/// and leave no zombie. `waitUntilExit` itself can miss the exit event and
/// wedge the suite forever (the PR #157/#158 wedge class); these tests pin
/// the replacement's contract on the real waitpid path.
final class ProcessReapTests: XCTestCase {
    private func spawn(_ executable: String, _ arguments: [String]) throws -> Process {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        // The child never inherits the suite's stdio pipes (the exit-wedge
        // class: a child holding the CI pipe write-ends past the suite).
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        return process
    }

    func testReapMapsNormalExitStatus() throws {
        let process = try spawn("/bin/sh", ["-c", "exit 3"])
        let outcome = reapChild(process)
        XCTAssertEqual(outcome.exitCode, 3, "the wait status maps to the child's exit code")
        // Fully reaped: the pid names NOTHING (a zombie still answers
        // kill(pid, 0); only a reap gives ESRCH).
        XCTAssertEqual(kill(process.processIdentifier, 0), -1, "no zombie left behind")
    }

    func testReapMapsSignalledChildToNonZero() throws {
        let process = try spawn("/bin/sleep", ["30"])
        let pid = process.processIdentifier
        XCTAssertEqual(kill(pid, SIGTERM), 0, "the child is up and takes the signal")
        let outcome = reapChild(process)
        // Two records can exist for one death: our reap reports the shell
        // convention (128+SIGTERM = 143); if Foundation's spawn monitor reaps
        // the child first (waitpid ECHILD), the fallback reports Foundation's
        // record (the raw signum, 15, on Darwin). Both are non-zero — the
        // product contract — and both end the wait.
        XCTAssertTrue(
            outcome.exitCode == 143 || outcome.exitCode == 15,
            "a signalled child reports a non-zero exit code, got \(outcome.exitCode)"
        )
        XCTAssertEqual(kill(pid, 0), -1, "no zombie left behind")
    }

    func testReapBackstopKillsAChildThatWillNotDie() throws {
        // A child that runs past the backstop is SIGKILLed and reaped by the
        // helper itself: the call RETURNS instead of parking on the child
        // (the wedge class). /bin/sleep has no children of its own, so the
        // backstop leaves nothing behind.
        let process = try spawn("/bin/sleep", ["30"])
        let pid = process.processIdentifier
        let outcome = reapChild(process, backstop: 0.3)
        XCTAssertTrue(
            outcome.exitCode == 137 || outcome.exitCode == 9,
            "the backstop-killed child reports non-zero (128+SIGKILL=137, or Foundation's raw 9), got \(outcome.exitCode)"
        )
        XCTAssertEqual(kill(pid, 0), -1, "the backstop left no zombie")
    }

    func testFastExitHammeringExercisesTheReapRace() throws {
        // The ECHILD/settle window: on Linux Foundation's spawn monitor can
        // reap the child concurrently with our waitpid, and the terminationStatus
        // getter traps if read before the exit state publishes. Hammer the
        // fast-exit path so the race is exercised rather than sampled once.
        // Either reaper reports exit 0, and either way no zombie is left.
        for _ in 0..<20 {
            // /bin/sh exists on both platforms (/bin/true does not on macOS).
            let process = try spawn("/bin/sh", ["-c", ""])
            let outcome = reapChild(process)
            XCTAssertEqual(outcome.exitCode, 0, "a fast exit reports 0 from either record")
            XCTAssertEqual(kill(process.processIdentifier, 0), -1, "no zombie left behind")
        }
    }
}
