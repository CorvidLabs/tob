import ArgumentParser
import Foundation
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import tob
@testable import TobKit

/// Release 0.3.1 prep: the `tob image` family no longer defaults to `generate`
/// (Leif's call, 'yes all yes', 2026-11-23) and the CLI + TobKit versions moved to
/// 0.3.1 together — the 0.3.0 finding.
final class TobCommandTests: XCTestCase {

    // MARK: - `tob image` subcommand contract

    /// Regression for the 0.3.1 prep: with the default subcommand dropped, an
    /// unknown word after `tob image` must fail the parse as a usage error and
    /// must never reach `GenerateImage`. Before the fix,
    /// `defaultSubcommand: GenerateImage.self` made `tob image statsu` silently
    /// run generate with "statsu" as the prompt.
    func testImageUnknownSubcommandFailsInsteadOfFallingThroughToGenerate() throws {
        do {
            // `tob image <unknown>` — the subparser has subcommands and no default,
            // so an unknown word must be a parse failure (unknown subcommand / usage).
            let resolved = try Image.parseAsRoot(["statsu"])
            XCTFail("`tob image statsu` must fail once the default subcommand is dropped, got \(resolved)")
        } catch {
            // The parse failed: a usage error. GenerateImage's run() is only ever
            // called after a successful parse, so it was never reached.
        }
    }

    /// The legitimate path must keep working now that the default subcommand is
    /// gone: `tob image generate <prompt>` still resolves to GenerateImage.
    func testImageGenerateSubcommandStillResolvesWhenDefaultIsDropped() throws {
        let resolved = try Image.parseAsRoot(["generate", "a cat"])
        XCTAssertTrue(resolved is GenerateImage, "got \(resolved)")
    }

    // MARK: - version agreement

    /// The CLI version literal and the TobKit version must both be 0.3.1 and
    /// must match (the 0.3.0 finding: they drifted to 0.3.0 / 0.2.0).
    func testCLIVersionLiteralAndTobKitVersionAreBothThreePointOneAndMatch() {
        XCTAssertEqual(Tob.configuration.version, "0.3.1", "the `tob --version` literal must be 0.3.1")
        XCTAssertEqual(TobKit().version, "0.3.1", "TobKit.version must be 0.3.1")
    }

    // MARK: - `tob quest` subcommand contract (quest-writes follow-up)

    /// `tob quest block <id> <reason>`: against a temp TOB_QUESTS root the
    /// command marks the quest blocked with the reason, and the quest's own
    /// records carry it (status blocked + blocked_reason).
    func testQuestBlockMarksQuestBlockedAndReason() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-quest-block-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")

        setenv("TOB_QUESTS", root.path, 1)
        defer { setenv("TOB_QUESTS", "", 1) }

        var command = try QuestBlock.parseAsRoot(["q-1", "Waiting on Flint"])
        try command.run()

        let loaded = try Quest.loadQuest(root: root, id: quest.id)
        XCTAssertEqual(loaded.status, .blocked, "the quest must be blocked")
        XCTAssertEqual(loaded.blockedReason, "Waiting on Flint", "the block must carry the reason")

        let handoff = try Quest.handoff(root: root, questId: quest.id)
        XCTAssertEqual(handoff.quest.status, .blocked)
        XCTAssertEqual(handoff.blockedReason, "Waiting on Flint")

        // The CLI renders the reason in list and handoff output (REQ-core-18).
        var list = try QuestList.parseAsRoot([])
        let listed = try captureStdout { try list.run() }
        XCTAssertTrue(listed.contains("blocked: Waiting on Flint"), "list must render the reason, got: \(listed)")

        var handoffCommand = try QuestHandoff.parseAsRoot([quest.id])
        let printed = try captureStdout { try handoffCommand.run() }
        XCTAssertTrue(printed.contains("blocked: Waiting on Flint"), "handoff must render the reason, got: \(printed)")
    }

    /// `tob quest loop <id> --json`: prints the loop snapshot JSON and nothing
    /// else; the printed JSON decodes as a QuestLoopSnapshot and carries the goal.
    func testQuestLoopJSONFlagPrintsSnapshotJSONThatDecodesAndContainsTheGoal() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-quest-loop-json-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        setenv("TOB_QUESTS", root.path, 1)
        defer { setenv("TOB_QUESTS", "", 1) }

        let output = try runQuestLoopCapture(["q-1", "--json"])

        guard let data = output.data(using: .utf8) else {
            return XCTFail("the loop --json output was not utf8 text: \(output)")
        }
        let snapshot = try JSONDecoder().decode(QuestLoopSnapshot.self, from: data)
        XCTAssertEqual(snapshot.id, quest.id, "the snapshot names the quest")
        XCTAssertEqual(snapshot.goal, "Fix the login bug", "the snapshot carries the goal")
        XCTAssertEqual(snapshot.status, .waiting)
    }

    /// `tob quest loop <id> --json` on an unknown id exits non-zero, plain error.
    func testQuestLoopJSONUnknownIdExitsNonZero() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-quest-loop-json-unknown-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        setenv("TOB_QUESTS", root.path, 1)
        defer { setenv("TOB_QUESTS", "", 1) }

        do {
            _ = try runQuestLoopCapture(["q-nope", "--json"])
            return XCTFail("`tob quest loop q-nope --json` must exit non-zero on an unknown id")
        } catch {
            guard let code = error as? ExitCode else {
                return XCTFail("the unknown-id loop run must fail with ExitCode, got \(error)")
            }
            XCTAssertEqual(code.rawValue, 1, "the unknown-id loop run must exit 1")
        }
    }

    // MARK: - helpers

    /// Run `tob quest loop <id> --json` the way the CLI runs it and capture the
    /// plain stdout the command prints, so the test can decode the JSON it produced.
    private func runQuestLoopCapture(_ arguments: [String]) throws -> String {
        var command = try QuestLoop.parseAsRoot(arguments)
        return try captureStdout { try command.run() }
    }

    /// Run `body` with stdout redirected into a pipe and return what it printed.
    /// Restores stdout and closes the pipe fds on every path, including throws.
    private func captureStdout(_ body: () throws -> Void) throws -> String {
        var fds = [Int32](arrayLiteral: -1, -1)
        let pipeResult = fds.withUnsafeMutableBufferPointer { pipe($0.baseAddress!) }
        precondition(pipeResult == 0, "could not create the capture pipe")
        fflush(stdout)
        let savedStdout = dup(STDOUT_FILENO)
        precondition(savedStdout >= 0, "could not save stdout")
        defer {
            dup2(savedStdout, STDOUT_FILENO)
            close(savedStdout)
            close(fds[1])
            close(fds[0])
        }
        let dupResult = dup2(fds[1], STDOUT_FILENO)
        precondition(dupResult >= 0, "could not redirect stdout into the capture pipe")
        do {
            try body()
            fflush(stdout)
            // readDataToEndOfFile only reaches EOF when every writer of the pipe
            // is closed — and both fd 1 (dup2'd above) and fds[1] are writers in
            // this very process. Restore the real stdout and close the write
            // ends before reading, or the read blocks forever.
            dup2(savedStdout, STDOUT_FILENO)
            close(fds[1])
            let data = try FileHandle(fileDescriptor: fds[0], closeOnDealloc: false).readDataToEndOfFile()
            return String(data: data, encoding: .utf8) ?? ""
        } catch {
            throw error
        }
    }
}
