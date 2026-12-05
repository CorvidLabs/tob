import Foundation
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import TobKit
@testable import RuneCore

/**
 Stage-1 port tests for the rune Swift backend slice (`rune-harness-backend`
 change, stage 1): the `Result` envelope, the pty_runner port pieces (exec-argv
 fidelity, script, UTF-8 stream decoder, output limiter, signal handling) and a
 REAL pty spawn/echo/read through the ported runner.

 No mock servers, no RPC harnesses — the PTY test drives the real forkpty path
 (TOB-9: the real thing is under test, here the ported runner).
 */
final class RunePTYTests: XCTestCase {

    // MARK: - Result envelope (rune/result.rb → RuneResult)

    func testRuneResultSuccessEnvelope() {
        let ok = RuneResult.success(["exit_code": 0] as [String: Any], exitCode: 0)
        XCTAssertEqual(ok.status, .ok)
        XCTAssertTrue(ok.success)
        XCTAssertFalse(ok.failure)
        XCTAssertEqual(ok.effectiveExitCode, 0)
        XCTAssertNil(ok.error)
    }

    func testRuneResultFailureEnvelopeAndExitCodeDefault() {
        let bad = RuneResult.failure("boom", data: ["exit_code": 1] as [String: Any], exitCode: 1)
        XCTAssertEqual(bad.status, .error)
        XCTAssertFalse(bad.success)
        XCTAssertEqual(bad.effectiveExitCode, 1)

        // No override recorded: the usual success=0 / failure=1 mapping.
        XCTAssertEqual(RuneResult.success(nil, exitCode: nil).effectiveExitCode, 0)
        XCTAssertEqual(RuneResult.failure("nope").effectiveExitCode, 1)
    }

    // MARK: - ExecArgv (rune/exec_argv.rb)

    func testExecArgvForSpawnForcesExactExecForSingleElementArgv() {
        let argv = RuneExecArgv.forSpawn(["/opt/my program"], argv: true)
        XCTAssertEqual(argv.count, 1)
        XCTAssertEqual(argv[0].count, 2)
        XCTAssertEqual(argv[0][0], "/opt/my program")
        XCTAssertEqual(argv[0][1], "/opt/my program")
    }

    func testExecArgvForSpawnKeepsMultiElementArgvUntouched() {
        let argv = RuneExecArgv.forSpawn(["cargo", "clippy", "--tests"], argv: true)
        XCTAssertEqual(argv.count, 1)
        XCTAssertEqual(argv[0], ["cargo", "clippy", "--tests"])
    }

    func testExecArgvForSpawnStringCommandKeepsCommandLineMeaning() {
        let argv = RuneExecArgv.forSpawn(["echo hi"], argv: false)
        XCTAssertEqual(argv.count, 1)
        XCTAssertEqual(argv[0], ["echo hi"])
    }

    // MARK: - UTF8StreamDecoder (rune/utf8_stream_decoder.rb)

    func testUTF8DecoderReassemblesMultibyteCharacterSplitAcrossChunks() {
        let decoder = RuneUTF8StreamDecoder()
        let bytes = Array("🎉 party".utf8)
        let firstBytes: [UInt8] = Array(bytes[0..<2])
        let secondBytes: [UInt8] = Array(bytes[2..<bytes.count])

        XCTAssertEqual(decoder.decode(Data(firstBytes)), "")
        XCTAssertEqual(decoder.decode(Data(secondBytes)), "🎉 party")
        XCTAssertEqual(decoder.finish(), "")
    }

    func testUTF8DecoderCarriesIncompleteSuffixAcrossChunks() {
        let decoder = RuneUTF8StreamDecoder()
        let first = Data([0xF0]) // lead byte of a 4-byte sequence, incomplete
        let second = Data([0x9F, 0x8E, 0x89]) // the continuation bytes

        XCTAssertEqual(decoder.decode(first), "")
        XCTAssertEqual(decoder.decode(second), "🎉")
        XCTAssertEqual(decoder.finish(), "")
    }

    func testUTF8DecoderScrubsInvalidUtf8() {
        let decoder = RuneUTF8StreamDecoder()
        let decoded = decoder.decode(Data([0xFF, 0x61]))
        let firstChar = decoded.first.map { String($0) } ?? ""
        let lastChar = decoded.last.map { String($0) } ?? ""
        XCTAssertEqual(firstChar, "\u{FFFD}")
        XCTAssertEqual(lastChar, "a")
    }

    // MARK: - OutputLimiter (rune/output_limiter.rb)

    func testTruncateMiddleUnderBudgetReturnsTextUnchanged() {
        let (bounded, omitted) = RuneOutputLimiter.truncateMiddle("hello world", maxBytes: 100)
        XCTAssertEqual(bounded, "hello world")
        XCTAssertEqual(omitted, 0)
    }

    func testTruncateMiddleOverBudgetKeepsHeadAndTailWithMarker() {
        let text = String(repeating: "a", count: 1000)
        let (bounded, omitted) = RuneOutputLimiter.truncateMiddle(text, maxBytes: 100)
        XCTAssertEqual(omitted, 900)
        XCTAssertTrue(bounded.contains("omitted by --max-output"))
        XCTAssertTrue(bounded.hasPrefix("a"))
        XCTAssertTrue(bounded.count < text.count)
    }

    func testTailLinesKeepsLastNLinesAndReportsOmitted() {
        let text = "one\ntwo\nthree\n"
        let (bounded, omitted) = RuneOutputLimiter.tailLines(text, lineCount: 2)
        XCTAssertEqual(omitted, 1)
        XCTAssertEqual(bounded, "two\nthree\n")
    }

    func testTailLinesIsCarriageReturnAware() {
        let text = "one\r\ntwo\r\nthree\r\n"
        let (bounded, omitted) = RuneOutputLimiter.tailLines(text, lineCount: 2)
        XCTAssertEqual(omitted, 1)
        XCTAssertEqual(bounded, "two\r\nthree\r\n")
    }

    // MARK: - SignalHandler (rune/signal_handler.rb) — testable core

    func testAbortedExitCodeIs128PlusSigno() {
        let aborted = RuneSignalHandler.Aborted(signalName: "INT")
        XCTAssertEqual(aborted.signalName, "INT")
        XCTAssertEqual(aborted.exitCode, 130)

        let abortedTerm = RuneSignalHandler.Aborted(signalName: "TERM")
        XCTAssertEqual(abortedTerm.signalName, "TERM")
        XCTAssertEqual(abortedTerm.exitCode, 143)
    }

    func testSignalForwarderAbortsOnSecondSignalWithinBurstWindow() {
        let queue = RuneSignalQueue()
        queue.enqueue("INT")
        queue.enqueue("INT")
        let forwarder = RuneSignalForwarder(pid: 1234, queue: queue)
        let abort = forwarder.forward()
        XCTAssertNotNil(abort)
    }

    func testSignalForwarderDoesNotAbortOnSingleSignal() {
        let queue = RuneSignalQueue()
        queue.enqueue("INT")
        let forwarder = RuneSignalForwarder(pid: 1234, queue: queue)
        let abort = forwarder.forward()
        XCTAssertNil(abort)
    }

    // MARK: - Real PTY spawn / echo / read

    func testRealPtySpawnEchoReadThroughPortedRunner() {
        let runner = RunePTYRunner(
            argv: ["/bin/sh", "-c", "printf 'rune-pty-hello\\n'"],
            timeoutSeconds: 20,
            onOutput: nil
        )
        let result = runner.run()

        XCTAssertEqual(result.status, .ok)
        XCTAssertEqual(result.effectiveExitCode, 0)
        let clean = result.data?["clean_output"] as? String ?? ""
        XCTAssertTrue(clean.contains("rune-pty-hello"), "clean_output was \(clean)")
        let raw = result.data?["raw_output"] as? String ?? ""
        XCTAssertTrue(raw.contains("rune-pty-hello"))
    }

    func testRealPtyRunnerReportsChildExitCode() {
        let runner = RunePTYRunner(argv: ["/bin/sh", "-c", "exit 3"], timeoutSeconds: 20, onOutput: nil)
        let result = runner.run()

        XCTAssertEqual(result.status, .ok)
        XCTAssertEqual(result.effectiveExitCode, 3)
        let code = result.data?["exit_code"] as? Int
        XCTAssertEqual(code, 3)
    }
}