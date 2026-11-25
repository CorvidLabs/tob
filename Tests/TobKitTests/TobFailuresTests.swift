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

        XCTAssertEqual(TobKit.readVaultNote(relativePath: "agents/inbox/2026-11-22-read-me.md", root: root), .contents("hello note"))
        XCTAssertEqual(TobKit.readVaultNote(relativePath: "inbox/2026-11-22-read-me.md", root: root), .contents("hello note"))
    }

    func testReadVaultNoteReturnsMissingWhenTheNoteIsMissing() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("tob-vault-read-missing-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        XCTAssertEqual(TobKit.readVaultNote(relativePath: "agents/inbox/nope.md", root: root), .missing)
    }

    func testReadVaultNoteRefusesPeoplePaths() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("tob-vault-read-people-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let agents = root.appendingPathComponent("agents", isDirectory: true)
        let inbox = agents.appendingPathComponent("inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        let url = inbox.appendingPathComponent("2026-11-22-read-me.md", isDirectory: false)
        try "hello note".write(to: url, atomically: true, encoding: .utf8)
        XCTAssertEqual(TobKit.readVaultNote(relativePath: "people/leif/x.md", root: root), .refused)
    }

    // MARK: - symlink escapes: a resolved path outside the resolved agents/ is refused

    func testReadVaultNoteRefusesSymlinkEscapingToPeople() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("tob-vault-read-escape-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let agents = root.appendingPathComponent("agents", isDirectory: true)
        let inbox = agents.appendingPathComponent("inbox", isDirectory: true)
        let people = root.appendingPathComponent("people/leif", isDirectory: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: people, withIntermediateDirectories: true)
        let target = people.appendingPathComponent("secret.md", isDirectory: false)
        try "human note".write(to: target, atomically: true, encoding: .utf8)
        let link = inbox.appendingPathComponent("sneaky.md", isDirectory: false)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: target)

        XCTAssertEqual(TobKit.readVaultNote(relativePath: "agents/inbox/sneaky.md", root: root), .refused)
    }

    func testReadVaultNoteRefusesSymlinkedParentFolder() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("tob-vault-read-escape-folder-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let agents = root.appendingPathComponent("agents", isDirectory: true)
        let outside = root.appendingPathComponent("outside", isDirectory: true)
        try FileManager.default.createDirectory(at: agents, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: outside, withIntermediateDirectories: true)
        let note = outside.appendingPathComponent("note.md", isDirectory: false)
        try "human note".write(to: note, atomically: true, encoding: .utf8)
        try FileManager.default.createSymbolicLink(
            at: agents.appendingPathComponent("inbox", isDirectory: true),
            withDestinationURL: outside
        )

        XCTAssertEqual(TobKit.readVaultNote(relativePath: "agents/inbox/note.md", root: root), .refused)
    }

    func testReadVaultNoteRefusesDanglingOutsideSymlinkAndMissesDanglingInside() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("tob-vault-read-dangling-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let agents = root.appendingPathComponent("agents", isDirectory: true)
        let inbox = agents.appendingPathComponent("inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        let outsideTarget = root.appendingPathComponent("outside.md", isDirectory: false)
        try FileManager.default.createSymbolicLink(
            at: inbox.appendingPathComponent("out.md", isDirectory: false),
            withDestinationURL: outsideTarget
        )
        try FileManager.default.createSymbolicLink(
            at: inbox.appendingPathComponent("in.md", isDirectory: false),
            withDestinationURL: inbox.appendingPathComponent("never-created.md", isDirectory: false)
        )

        // A dangling symlink (target absent) resolves to its own path: nothing is
        // readable, so it reports .missing — for both inside and outside targets.
        XCTAssertEqual(TobKit.readVaultNote(relativePath: "agents/inbox/out.md", root: root), .missing, "a dangling symlink is a missing note while its target is absent")
        XCTAssertEqual(TobKit.readVaultNote(relativePath: "agents/inbox/in.md", root: root), .missing)

        // The refusal tracks the target: once the outside target exists, the same
        // path resolves outside the resolved agents/ and is refused.
        try "human note".write(to: outsideTarget, atomically: true, encoding: .utf8)
        XCTAssertEqual(TobKit.readVaultNote(relativePath: "agents/inbox/out.md", root: root), .refused, "the same path refuses once its target exists outside agents/")
    }

    // MARK: - refusal message: says refused, never suggests creating the note

    func testRefusedNoteFailureSaysRefusedAndNeverSuggestsCreate() {
        let failure = TobFailure(failed: "note read", subject: "agents/inbox/sneaky.md", nextAction: "refused — the path resolves outside the agent vault's agents/ directory (agent notes only)")
        let message = failure.message
        XCTAssertTrue(message.contains("refused"), "the refusal line says refused: \(message)")
        XCTAssertTrue(message.contains("agents/inbox/sneaky.md"), "the line names the refused path: \(message)")
        XCTAssertFalse(message.contains("tob vault new"), "the refusal never suggests creating the note: \(message)")
    }
}