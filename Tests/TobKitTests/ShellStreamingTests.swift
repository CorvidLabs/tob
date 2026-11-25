import XCTest
@testable import TobKit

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
}
