import XCTest
@testable import TobKit

/// The tob6 change: `tob status` and `tob doctor` exit non-zero when a child check fails,
/// with a plain failure line that names the failure and the next action; a missing vault-note
/// read exits non-zero, names the note, and says what to do next, while a present note still
/// reads clean (TOB-2, TOB-6, REQ-core-4/5/17).
final class TobFailuresTests: XCTestCase {

    // MARK: - chough status: a real child failure, or a muted missing session

    func testChoughStatusRealChildFailureFails() {
        let result = Shell.Result(exitCode: 1, standardOutput: "chough exploded", standardError: "chough exploded")
        XCTAssertTrue(TobKit.choughStatusFailed(result))
    }

    func testChoughStatusMutedMissingSessionIsNotAFailure() {
        let result = Shell.Result(exitCode: 1, standardOutput: "", standardError: "Error: no open session for key t11k")
        XCTAssertFalse(TobKit.choughStatusFailed(result), "a missing chough session stays a muted hint and a success")
    }

    func testChoughStatusSuccessIsNotAFailure() {
        let result = Shell.Result(exitCode: 0, standardOutput: "{}", standardError: "")
        XCTAssertFalse(TobKit.choughStatusFailed(result))
    }

    // MARK: - failure lines name the failure and the next action

    func testFailureLineNamesTheFailedCheckAndTheNextAction() {
        let failure = TobFailure(failed: "chough status", subject: "/Users/tob/Development/CorvidLabs/chough", exitCode: 1, nextAction: "run 'chough status' in /Users/tob/Development/CorvidLabs/chough and fix the failure")
        let message = failure.message
        XCTAssertTrue(message.contains("chough status"), "the line names the failed check: \(message)")
        XCTAssertTrue(message.contains("next action"), "the line says what to do next: \(message)")
        XCTAssertTrue(message.contains("run 'chough status'"), "the line names the next action: \(message)")
        XCTAssertTrue(message.contains("(exit 1)"), "the line carries the failed exit code: \(message)")
    }

    func testMissingNoteFailureNamesTheNoteAndTheNextAction() {
        let failure = TobFailure(failed: "note read", subject: "nope.md", nextAction: "run 'tob vault new <folder> \"<title>\"' to create the note")
        let message = failure.message
        XCTAssertTrue(message.contains("nope.md"), "the line names the missing note: \(message)")
        XCTAssertTrue(message.contains("next action"), "the line says what to do next: \(message)")
        XCTAssertTrue(message.contains("tob vault new"), "the line names the next action: \(message)")
    }

    // MARK: - missing-note read: a present note reads, a missing note does not

    func testReadVaultNoteReturnsContentsWhenTheNoteExists() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("tob-vault-read-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let agents = root.appendingPathComponent("agents", isDirectory: true)
        let inbox = agents.appendingPathComponent("inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        let url = inbox.appendingPathComponent("2026-11-22-read-me.md", isDirectory: false)
        try "hello note".write(to: url, atomically: true, encoding: .utf8)

        XCTAssertEqual(TobKit.readVaultNote(relativePath: "agents/inbox/2026-11-22-read-me.md", root: root), "hello note")
        XCTAssertEqual(TobKit.readVaultNote(relativePath: "inbox/2026-11-22-read-me.md", root: root), "hello note")
    }

    func testReadVaultNoteReturnsNilWhenTheNoteIsMissing() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("tob-vault-read-missing-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        XCTAssertNil(TobKit.readVaultNote(relativePath: "agents/inbox/nope.md", root: root))
    }

    func testReadVaultNoteRefusesPeoplePaths() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("tob-vault-read-people-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let agents = root.appendingPathComponent("agents", isDirectory: true)
        let inbox = agents.appendingPathComponent("inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        let url = inbox.appendingPathComponent("2026-11-22-read-me.md", isDirectory: false)
        try "hello note".write(to: url, atomically: true, encoding: .utf8)
        XCTAssertNil(TobKit.readVaultNote(relativePath: "people/leif/x.md", root: root))
    }
}