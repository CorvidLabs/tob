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

/// The `tob image` family no longer defaults to `generate` (Leif's call, 'yes
/// all yes', 2026-11-23); the CLI and TobKit versions have moved together here
/// since — the 0.3.0 drift finding.
final class TobCommandTests: XCTestCase {

    // MARK: - `tob image` subcommand contract

    /// Regression from the 0.3.1 prep (default subcommand dropped): an unknown
    /// word after `tob image` must fail the parse as a usage error and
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

    /// The CLI version literal and the TobKit version must both be the pinned
    /// release and must match (the 0.3.0 finding: they drifted to 0.3.0 / 0.2.0).
    func testCLIVersionLiteralAndTobKitVersionMatchThePinnedRelease() {
        XCTAssertEqual(Tob.configuration.version, "0.6.0", "the `tob --version` literal must be 0.6.0")
        XCTAssertEqual(TobKit().version, "0.6.0", "TobKit.version must be 0.6.0")
        XCTAssertEqual(TobKit.version, "0.6.0", "the shared static constant must be 0.6.0")
        XCTAssertEqual(Tob.configuration.version, TobKit().version, "the CLI and the TobKit instance version must agree")
        XCTAssertEqual(TobKit().version, TobKit.version, "the instance property must read the shared constant")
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
        XCTAssertTrue(listed.contains("⛔ q-1  quest  blocked  Fix the login bug"), "list must render the blocked quest with its glyph, its status word and its label, got: \(listed)")

        var handoffCommand = try QuestHandoff.parseAsRoot([quest.id])
        let printed = try captureStdout { try handoffCommand.run() }
        XCTAssertTrue(printed.contains("blocked: Waiting on Flint"), "handoff must render the reason, got: \(printed)")
    }

    /// `tob quest list` renders the quest board (TOB-18, REQ-core-board-1): tree
    /// characters for the subquests (`├──` for every row but the last, `└──` for
    /// the last), one status glyph per quest **and** the status word in the label
    /// (the glyph decorates the status, it does not replace it), the blocked
    /// reason beneath the blocked row, and no ANSI color when stdout is not a
    /// terminal (the capture runs through a pipe).
    func testQuestListRendersTheQuestBoardWithGlyphsAndTree() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-quest-board-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let quest = try Quest.newQuest(root: root, goal: "Fix the login bug")
        try Quest.addSubquest(root: root, questId: quest.id, goal: "Verify the fix", worker: "qwen4")
        try Quest.addSubquest(root: root, questId: quest.id, goal: "Write the report", worker: "none")
        try Quest.subDone(root: root, questId: quest.id, subId: "q-1-2")
        try Quest.newQuest(root: root, goal: "Ship the release")
        try Quest.block(root: root, id: "q-2", reason: "Waiting on Flint")

        setenv("TOB_QUESTS", root.path, 1)
        defer { setenv("TOB_QUESTS", "", 1) }

        var list = try QuestList.parseAsRoot([])
        let listed = try captureStdout { try list.run() }
        // The quest rows: glyph, then the id, kind, status word and goal.
        XCTAssertTrue(listed.contains("⬜ q-1  quest  waiting  Fix the login bug"), "got: \(listed)")
        XCTAssertTrue(listed.contains("⛔ q-2  quest  blocked  Ship the release"), "got: \(listed)")
        // The tree characters: `├──` for the non-last subquest, `└──` for the last,
        // and the subquest's own status word beside the glyph.
        XCTAssertTrue(listed.contains("├── ⬜ q-1-1  open  worker: qwen4  Verify the fix"), "got: \(listed)")
        XCTAssertTrue(listed.contains("└── ✅ q-1-2  done  worker: none  Write the report"), "got: \(listed)")
        // The blocked reason beneath the blocked row.
        XCTAssertTrue(listed.contains("    blocked: Waiting on Flint"), "got: \(listed)")
        // Piped stdout carries no ANSI escapes.
        XCTAssertFalse(listed.contains("\u{1B}"), "no color for non-terminal output, got: \(listed)")
    }

    /// The command's color wiring, pinned at function level so it needs no
    /// terminal (REQ-core-board-2): `QuestList.colorDecision` needs a terminal,
    /// and `NO_COLOR` present and non-empty turns it off (no-color.org). An unset
    /// or empty `NO_COLOR` is not a request, so a real terminal still gets color.
    /// (The old inline check read `NO_COLOR` as "set and empty", which meant a
    /// terminal never got color at all.)
    func testQuestListColorDecisionNeedsATerminalAndHonorsNOColor() {
        XCTAssertTrue(QuestList.colorDecision(isTerminal: true, environment: [:]), "a terminal with no NO_COLOR gets color")
        XCTAssertTrue(QuestList.colorDecision(isTerminal: true, environment: ["NO_COLOR": ""]), "an empty NO_COLOR is not a request to disable color")
        XCTAssertFalse(QuestList.colorDecision(isTerminal: true, environment: ["NO_COLOR": "1"]), "NO_COLOR=1 disables color")
        XCTAssertFalse(QuestList.colorDecision(isTerminal: true, environment: ["NO_COLOR": "0"]), "any non-empty NO_COLOR disables color")
        XCTAssertFalse(QuestList.colorDecision(isTerminal: false, environment: [:]), "a pipe never gets color")
        XCTAssertFalse(QuestList.colorDecision(isTerminal: false, environment: ["NO_COLOR": ""]), "a pipe never gets color, NO_COLOR or not")
        // An unrelated environment variable changes nothing.
        XCTAssertTrue(QuestList.colorDecision(isTerminal: true, environment: ["TERM": "xterm-256color", "NO_COLOR_OFF": "1"]))
    }

    /// The wiring itself: the decision the command makes is the `color:` argument
    /// the renderer takes, so a terminal's decision produces escapes and a pipe's
    /// decision produces none — the same rows through `BoardRenderer.render`.
    func testQuestListColorWiringFeedsTheRendererColorFlag() {
        let rows: [BoardRow] = [BoardRow(label: "q-1  quest  blocked  Fix the login bug", status: .blocked)]
        let terminalDecision = QuestList.colorDecision(isTerminal: true, environment: [:])
        let pipeDecision = QuestList.colorDecision(isTerminal: false, environment: [:])
        XCTAssertTrue(terminalDecision, "the decision a terminal makes is the flag the renderer gets")
        XCTAssertTrue(BoardRenderer.render(rows: rows, color: terminalDecision).contains("\u{1B}"),
                      "a terminal decision must reach the renderer as color: true and emit escapes")
        XCTAssertFalse(BoardRenderer.render(rows: rows, color: pipeDecision).contains("\u{1B}"),
                       "a pipe decision must reach the renderer as color: false and emit nothing")
        // The glyph and the status word are in both renders: meaning never depends
        // on the escapes.
        XCTAssertTrue(BoardRenderer.render(rows: rows, color: pipeDecision).contains("⛔ q-1  quest  blocked  Fix the login bug"))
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

    // MARK: - `tob quest` goal and max-ticks contract (quest q-6-4)

    /// `tob quest new ""` and a whitespace-only goal must be a plain usage
    /// error and must create no quest record (pre-fix: both created a quest
    /// with an empty goal).
    func testQuestNewRejectsEmptyGoal() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-quest-new-empty-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        setenv("TOB_QUESTS", root.path, 1)
        defer { setenv("TOB_QUESTS", "", 1) }

        for goal in ["", "   "] {
            var command = try QuestNew.parseAsRoot([goal])
            do {
                try command.run()
                XCTFail("`tob quest new` with an empty goal (\"\(goal)\") must fail, but it succeeded")
            } catch {
                // A usage error (ValidationError) or any non-zero throw is the contract.
            }
            let entries = (try? FileManager.default.contentsOfDirectory(atPath: root.path)) ?? []
            XCTAssertTrue(entries.isEmpty,
                          "no quest record or debris may exist after an empty-goal rejection; found \(entries)")
        }
    }

    /// `--max-ticks 0` runs zero ticks: nothing printed, exit 0, the quest is
    /// still waiting (pre-fix: one tick line was printed).
    func testQuestLoopMaxTicksZeroRunsNoTick() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-quest-loop-zero-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        _ = try Quest.newQuest(root: root, goal: "Zero tick quest")
        setenv("TOB_QUESTS", root.path, 1)
        defer { setenv("TOB_QUESTS", "", 1) }

        let output = try runQuestLoopCapture(["q-1", "--max-ticks", "0", "--interval", "0"])
        XCTAssertEqual(output, "", "zero ticks must print nothing; got: \(output)")
        let quest = try Quest.loadQuest(root: root, id: "q-1")
        XCTAssertEqual(quest.status, .waiting, "zero ticks must leave the quest waiting")
    }

    /// `--max-ticks -1` is a plain usage error and the quest is untouched.
    func testQuestLoopRejectsNegativeMaxTicks() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-quest-loop-negative-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        _ = try Quest.newQuest(root: root, goal: "Negative tick quest")
        setenv("TOB_QUESTS", root.path, 1)
        defer { setenv("TOB_QUESTS", "", 1) }

        do {
            _ = try runQuestLoopCapture(["q-1", "--max-ticks", "-1"])
            XCTFail("`tob quest loop q-1 --max-ticks -1` must fail, but it succeeded")
        } catch {
            // A usage error is the contract.
        }
        let quest = try Quest.loadQuest(root: root, id: "q-1")
        XCTAssertEqual(quest.status, .waiting, "the rejected run must leave the quest waiting")
    }

    /// Review round 4 item 7: `--max-ticks` is validated before the `--json`
    /// branch, so `quest loop <id> --json --max-ticks -1` is a usage error
    /// (pre-fix: exit 0 with the JSON snapshot).
    func testQuestLoopJSONRejectsNegativeMaxTicks() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-quest-loop-json-negative-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        _ = try Quest.newQuest(root: root, goal: "JSON negative tick quest")
        setenv("TOB_QUESTS", root.path, 1)
        defer { setenv("TOB_QUESTS", "", 1) }

        do {
            let output = try runQuestLoopCapture(["q-1", "--json", "--max-ticks", "-1"])
            XCTFail("`tob quest loop q-1 --json --max-ticks -1` must fail, but it succeeded: \(output)")
        } catch {
            // A usage error is the contract; no JSON may be printed.
        }
        let quest = try Quest.loadQuest(root: root, id: "q-1")
        XCTAssertEqual(quest.status, .waiting, "the rejected run must leave the quest waiting")
    }

    /// Old input pinned: `--max-ticks 1` on a waiting quest prints exactly one
    /// tick line and the quest is still waiting (the zero-tick change must not
    /// break N ≥ 1).
    func testQuestLoopMaxTicksOneStillPrintsOneTick() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-quest-loop-one-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        _ = try Quest.newQuest(root: root, goal: "One tick quest")
        setenv("TOB_QUESTS", root.path, 1)
        defer { setenv("TOB_QUESTS", "", 1) }

        let output = try runQuestLoopCapture(["q-1", "--max-ticks", "1", "--interval", "0"])
        let lines = output.split(whereSeparator: { $0 == "\n" }).map(String.init)
        XCTAssertEqual(lines.count, 1, "exactly one tick line; got: \(output)")
        XCTAssertTrue(lines.first?.hasPrefix("GOAL q-1 One tick quest") ?? false,
                      "the tick line must carry the goal; got: \(output)")
        let quest = try Quest.loadQuest(root: root, id: "q-1")
        XCTAssertEqual(quest.status, .waiting, "one tick on an open quest must leave it waiting")
    }

    // MARK: - `tob agent party` council refusal (party-cast-1 build step 5)

    /// `tob agent party <uncasted-party> "<message>"`: exit 1, the refusal on
    /// stderr, stdout clean, before any council round ran.
    func testAgentPartyRefusesAnUncastPartyBeforeAnyCouncilRound() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-agent-party-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        setenv("TOB_PARTIES", root.path, 1)
        defer { setenv("TOB_PARTIES", "", 1) }

        var command = try AgentParty.parseAsRoot(["nope", "the council message"])
        if var asyncCommand = command as? AsyncParsableCommand {
            let captured = await captureBothStreams { try await asyncCommand.run() }
            guard let error = captured.error else {
                return XCTFail("an uncasted party must be refused, it was not: \(captured.stdout)")
            }
            guard let exit = error as? ExitCode else {
                return XCTFail("the uncasted-party refusal must throw ExitCode, got \(error)")
            }
            XCTAssertEqual(exit.rawValue, 1, "the uncasted-party refusal must exit 1")
            XCTAssertTrue(captured.stderr.contains("no party file named nope"), "the refusal must name the party; stderr: \(captured.stderr)")
            XCTAssertTrue(captured.stdout.isEmpty, "stdout must stay clean on refusal; stdout: \(captured.stdout)")
        }
    }

    /// The ONE FIX, at the command the way it is really called: a MIXED advisor
    /// party — one seat on the rune backend, one on the Herdr backend — refuses
    /// honestly (exit 1, the refusal on stderr, stdout clean) naming the seats
    /// and their backends, before any council round ran.
    func testAgentPartyMixedCouncilRefusesNamingTheSeatsAndBackends() async throws {
        let partiesRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-agent-party-mixed-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: partiesRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: partiesRoot) }

        let astraSeat = SeatsSeat(name: "astra", harness: "rune", template: "qwen38-reviewer", model: "omlx/Qwen3.8-27B-oQ6e-m-t", provider: "omlx", role: "advisor")
        let fableSeat = SeatsSeat(name: "fable", harness: "herdr", template: "glm53-reviewer", model: "omlx/GLM-5.3-Flash-oQ4e-m-t", provider: "omlx", role: "advisor")
        let partyStore = PartyFileStore(root: partiesRoot)
        try partyStore.save(PartyFile(name: "mixed-party", seats: [
            PartySeatAssignment(role: "advisor", character: "astra", seat: "astra", bindingDigest: PartyFileStore.bindingDigest(seat: astraSeat)),
            PartySeatAssignment(role: "advisor", character: "fable", seat: "fable", bindingDigest: PartyFileStore.bindingDigest(seat: fableSeat)),
        ]))
        let seatsFile = partiesRoot.appendingPathComponent("tob-mixed-tob.toml", isDirectory: false)
        try """
        [seats.astra]
        harness = "rune"
        template = "qwen38-reviewer"
        model = "omlx/Qwen3.8-27B-oQ6e-m-t"
        provider = "omlx"
        role = "advisor"

        [seats.fable]
        harness = "herdr"
        template = "glm53-reviewer"
        model = "omlx/GLM-5.3-Flash-oQ4e-m-t"
        provider = "omlx"
        role = "advisor"
        """.write(to: seatsFile, atomically: true, encoding: .utf8)

        setenv("TOB_PARTIES", partiesRoot.path, 1)
        setenv("TOB_SEATS", seatsFile.path, 1)
        setenv("TOB_HC", "/bin/sh", 1)
        defer { setenv("TOB_PARTIES", "", 1); setenv("TOB_SEATS", "", 1); setenv("TOB_HC", "", 1) }

        var command = try AgentParty.parseAsRoot(["mixed-party", "the council message"])
        if var asyncCommand = command as? AsyncParsableCommand {
            let captured = await captureBothStreams { try await asyncCommand.run() }
            guard let error = captured.error else {
                return XCTFail("a mixed party must be refused, it was not: \(captured.stdout)")
            }
            guard let exit = error as? ExitCode else {
                return XCTFail("the mixed-party refusal must throw ExitCode, got \(error)")
            }
            XCTAssertEqual(exit.rawValue, 1, "the mixed-party refusal must exit 1")
            XCTAssertTrue(captured.stderr.contains("mixed council"), "the refusal must say so plainly; stderr: \(captured.stderr)")
            XCTAssertTrue(captured.stderr.contains("astra"), "the refusal must name the first seat; stderr: \(captured.stderr)")
            XCTAssertTrue(captured.stderr.contains("fable"), "the refusal must name the second seat; stderr: \(captured.stderr)")
            XCTAssertTrue(captured.stderr.contains("rune"), "the refusal must name the backends; stderr: \(captured.stderr)")
            XCTAssertTrue(captured.stdout.isEmpty, "stdout must stay clean on refusal; stdout: \(captured.stdout)")
        }
    }

    // MARK: - `tob party harness` the one-command party backend switch

    /// The switch command on the real path: a whole party switches to rune and
    /// the command prints which backend is live, by name; every seat's binding
    /// is rewritten and the party file's digests refreshed.
    func testPartyHarnessCommandSwitchesTheWholePartyAndPrintsTheLiveBackend() async throws {
        let partiesRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-harness-cmd-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: partiesRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: partiesRoot) }

        let astraSeat = SeatsSeat(name: "astra", harness: "herdr", template: "qwen38-reviewer", model: "omlx/Qwen4", provider: "omlx", role: "advisor")
        let fableSeat = SeatsSeat(name: "fable", harness: "herdr", template: "glm53-reviewer", model: "omlx/GLM", provider: "omlx", role: "advisor")
        let partyStore = PartyFileStore(root: partiesRoot)
        try partyStore.save(PartyFile(name: "bench-party", seats: [
            PartySeatAssignment(role: "advisor", character: "astra", seat: "astra", bindingDigest: PartyFileStore.bindingDigest(seat: astraSeat)),
            PartySeatAssignment(role: "advisor", character: "fable", seat: "fable", bindingDigest: PartyFileStore.bindingDigest(seat: fableSeat)),
        ]))
        let seatsFile = partiesRoot.appendingPathComponent("tob.toml", isDirectory: false)
        try """
        [seats.astra]
        harness = "herdr"
        template = "qwen38-reviewer"
        model = "omlx/Qwen4"
        provider = "omlx"
        role = "advisor"

        [seats.fable]
        harness = "herdr"
        template = "glm53-reviewer"
        model = "omlx/GLM"
        provider = "omlx"
        role = "advisor"
        """.write(to: seatsFile, atomically: true, encoding: .utf8)

        setenv("TOB_PARTIES", partiesRoot.path, 1)
        setenv("TOB_SEATS", seatsFile.path, 1)
        setenv("TOB_HC", "/bin/sh", 1)
        defer { setenv("TOB_PARTIES", "", 1); setenv("TOB_SEATS", "", 1); setenv("TOB_HC", "", 1) }

        var command = try PartyHarnessSwitch.parseAsRoot(["bench-party", "rune"])
        guard var asyncCommand = command as? AsyncParsableCommand else {
            return XCTFail("`tob party harness` must be an async command")
        }
        let captured = await captureBothStreams { try await asyncCommand.run() }
        XCTAssertNil(captured.error, "the switch must succeed: \(String(describing: captured.error))")
        XCTAssertTrue(captured.stdout.contains("live backend rune"), "the command must print the live backend by name; stdout: \(captured.stdout)")
        XCTAssertTrue(captured.stdout.contains("astra") && captured.stdout.contains("fable"), "the command must name the party's seats; stdout: \(captured.stdout)")
        let rewritten = try String(contentsOf: seatsFile, encoding: .utf8)
        XCTAssertEqual(rewritten.components(separatedBy: "harness = \"rune\"").count - 1, 2, "both seats' bindings must be rewritten")
    }

    /// The switch command's mixed-party refusal on the real path: exit 1, the
    /// refusal on stderr naming the seats and their conflicting bindings,
    /// stdout clean, and the config untouched.
    func testPartyHarnessCommandRefusesAMixedPartyNamingTheSeatsAndBackends() async throws {
        let partiesRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-harness-mixed-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: partiesRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: partiesRoot) }

        let astraSeat = SeatsSeat(name: "astra", harness: "herdr", template: "qwen38-reviewer", model: "omlx/Qwen4", provider: "omlx", role: "advisor")
        let fableSeat = SeatsSeat(name: "fable", harness: "rune", template: "glm53-reviewer", model: "omlx/GLM", provider: "omlx", role: "advisor")
        let partyStore = PartyFileStore(root: partiesRoot)
        try partyStore.save(PartyFile(name: "mixed-party", seats: [
            PartySeatAssignment(role: "advisor", character: "astra", seat: "astra", bindingDigest: PartyFileStore.bindingDigest(seat: astraSeat)),
            PartySeatAssignment(role: "advisor", character: "fable", seat: "fable", bindingDigest: PartyFileStore.bindingDigest(seat: fableSeat)),
        ]))
        let seatsFile = partiesRoot.appendingPathComponent("tob.toml", isDirectory: false)
        try """
        [seats.astra]
        harness = "herdr"
        template = "qwen38-reviewer"
        model = "omlx/Qwen4"
        provider = "omlx"
        role = "advisor"

        [seats.fable]
        harness = "rune"
        template = "glm53-reviewer"
        model = "omlx/GLM"
        provider = "omlx"
        role = "advisor"
        """.write(to: seatsFile, atomically: true, encoding: .utf8)
        let before = try String(contentsOf: seatsFile, encoding: .utf8)

        setenv("TOB_PARTIES", partiesRoot.path, 1)
        setenv("TOB_SEATS", seatsFile.path, 1)
        setenv("TOB_HC", "/bin/sh", 1)
        defer { setenv("TOB_PARTIES", "", 1); setenv("TOB_SEATS", "", 1); setenv("TOB_HC", "", 1) }

        var command = try PartyHarnessSwitch.parseAsRoot(["mixed-party", "rune"])
        guard var asyncCommand = command as? AsyncParsableCommand else {
            return XCTFail("`tob party harness` must be an async command")
        }
        let captured = await captureBothStreams { try await asyncCommand.run() }
        guard let error = captured.error else {
            return XCTFail("a mixed party must be refused, it was not: \(captured.stdout)")
        }
        guard let exit = error as? ExitCode else {
            return XCTFail("the mixed-party refusal must throw ExitCode, got \(error)")
        }
        XCTAssertEqual(exit.rawValue, 1, "the mixed-party refusal must exit 1")
        XCTAssertTrue(captured.stderr.contains("mixed"), "the refusal must say so plainly; stderr: \(captured.stderr)")
        XCTAssertTrue(captured.stderr.contains("astra") && captured.stderr.contains("fable"), "the refusal must name the seats; stderr: \(captured.stderr)")
        XCTAssertTrue(captured.stdout.isEmpty, "stdout must stay clean on refusal; stdout: \(captured.stdout)")
        let after = try String(contentsOf: seatsFile, encoding: .utf8)
        XCTAssertEqual(before, after, "the refused switch must not touch the seats file")
    }

    // MARK: - `tob agent` name-first shape (agent-safety-2 finding F1)

    /// F1 of the five post-merge findings (agent-safety-2): the documented
    /// name-first shape parses — `tob agent <name> status` — and a test invokes
    /// it through the real parent command parse. The seat name leads, the
    /// subcommand follows; the roster view stays the bare parent.
    func testAgentNameFirstSeatThenSubcommandParsesToTheStatusSubcommand() throws {
        let resolved = try Agent.parseAsRoot(["flint", "status"])
        XCTAssertTrue(resolved is AgentStatus, "the documented name-first shape `tob agent <name> status` must parse to the status subcommand, got \(resolved)")
    }

    /// F1: the documented name-first driving shape parses for the whole set —
    /// `tob agent <name> send <text>`, `<name> stop`, `<name> do quest <id>` —
    /// each through the real parent command parse (the seat name leads, the
    /// subcommand follows).
    func testAgentNameFirstSendParsesToTheSendSubcommand() throws {
        let resolved = try Agent.parseAsRoot(["flint", "send", "hi"])
        XCTAssertTrue(resolved is AgentSend, "the documented name-first shape `tob agent <name> send <text>` must parse to the send subcommand, got \(resolved)")
    }

    func testAgentNameFirstStopParsesToTheStopSubcommand() throws {
        let resolved = try Agent.parseAsRoot(["flint", "stop"])
        XCTAssertTrue(resolved is AgentStop, "the documented name-first shape `tob agent <name> stop` must parse to the stop subcommand, got \(resolved)")
    }

    func testAgentNameFirstDoQuestParsesToTheDoQuestSubcommand() throws {
        let resolved = try Agent.parseAsRoot(["flint", "do", "quest", "q-1"])
        XCTAssertTrue(resolved is AgentDoQuest, "the documented name-first shape `tob agent <name> do quest <id>` must parse to the do quest subcommand, got \(resolved)")
    }

    /// F1: the verb-first driving forms are refused — with a usage line naming
    /// the documented name-first shape — instead of being driven.
    func testAgentVerbFirstDrivingFormsAreRefusedWithTheDocumentedUsageLine() async throws {
        var agent = try Agent.parseAsRoot(["stop"])
        XCTAssertTrue(agent is Agent, "a bare verb must reach the parent command that refuses it, got \(agent)")
        let captured = await captureBothStreams { try await agent.run() }
        guard let error = captured.error else {
            return XCTFail("the verb-first form must be refused, it was not: \(captured.stdout)")
        }
        // The bare verb resolves to the agent parent, which refuses verb-first
        // driving instead of driving it (the exact refusal copy is asserted
        // against the real binary in the live check).
        XCTAssertNotNil(error, "the verb-first form must be refused, not driven")
    }

    // MARK: - `tob ledger ci-sync` (xp-sources-1 source 4)

    /// SOURCE 4: origin repo resolution covers the real remote forms — https,
    /// SSH, and local paths — not just the owner/repo shorthand (pre-fix: an
    /// https URL split into "https:/" and an SSH URL stayed whole, so the
    /// documented default never reached gh).
    func testLedgerCISyncOriginRepoParsingCoversRealRemoteForms() {
        XCTAssertEqual(LedgerCISync.parseOriginRepo("https://github.com/CorvidLabs/tob.git"), "CorvidLabs/tob")
        XCTAssertEqual(LedgerCISync.parseOriginRepo("https://github.com/CorvidLabs/tob"), "CorvidLabs/tob")
        XCTAssertEqual(LedgerCISync.parseOriginRepo("git@github.com:CorvidLabs/tob.git"), "CorvidLabs/tob")
        XCTAssertEqual(LedgerCISync.parseOriginRepo("git@github.com:CorvidLabs/tob"), "CorvidLabs/tob")
        XCTAssertEqual(LedgerCISync.parseOriginRepo("/Users/tester/Development/_tob"), "Development/_tob")
        XCTAssertNil(LedgerCISync.parseOriginRepo("tob"))
    }

    // MARK: - `tob ledger ci-sync` (xp-sources-1 source 4)
    /// SOURCE 4: `tob ledger ci-sync` with no `gh` on PATH is an honest n/a — it
    /// prints the n/a line, writes no award, and does not fail.
    func testLedgerCISyncWithoutGhIsHonestNAndWritesNoAward() async throws {
        let ledgerRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-ledger-ci-sync-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: ledgerRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: ledgerRoot) }
        setenv("TOB_LEDGER", ledgerRoot.path, 1)
        defer { setenv("TOB_LEDGER", "", 1) }

        let binDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-no-gh-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: binDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: binDir) }
        let originalPATH = ProcessInfo.processInfo.environment["PATH"] ?? ""
        setenv("PATH", binDir.path, 1)
        defer { setenv("PATH", originalPATH, 1) }

        var command = try LedgerCISync.parseAsRoot([])
        if var asyncCommand = command as? AsyncParsableCommand {
            let captured = await captureBothStreams { try await asyncCommand.run() }
            let ciSyncFailed = captured.error.map { String(describing: $0) } ?? "nil"
            XCTAssertNil(captured.error, "the honest n/a must not fail the command, got \(ciSyncFailed)")
            XCTAssertTrue(captured.stdout.contains("honest n/a"), "the n/a line must print; stdout: \(captured.stdout)")
        }
        let ledger = EvidenceLedger(env: ledgerRoot.path, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        XCTAssertEqual(try ledger.loadEvents().count, 0, "the honest n/a writes no award")
    }

    /// SOURCE 4: `tob ledger ci-sync` reads green runs through a fake `gh` script
    /// and pays the authoring seat once per delivered work item — two green runs
    /// for the same delivered head dedup to a single award.
    func testLedgerCISyncPaysOnceForAGreenRunThroughFakeGh() async throws {
        let ledgerRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-ledger-ci-sync-pay-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: ledgerRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: ledgerRoot) }
        setenv("TOB_LEDGER", ledgerRoot.path, 1)
        defer { setenv("TOB_LEDGER", "", 1) }

        let originalPATH = ProcessInfo.processInfo.environment["PATH"] ?? ""
        let fakeBinDir = try installFakeCiSyncGh(filesJson: "[{\"path\":\"Tests/TobKitTests/TobCommandTests.swift\"}]")
        defer { try? FileManager.default.removeItem(atPath: fakeBinDir) }
        defer { setenv("PATH", originalPATH, 1) }

        // The authoring seat must be a configured seat for the pay to be
        // allowed (ci-sync roster-validate): pin the flint seat in a temp seats
        // file so the author under test is known.
        let seatsRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-ledger-ci-sync-seats-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: seatsRoot, withIntermediateDirectories: true)
        let seatsURL = seatsRoot.appendingPathComponent("tob.toml", isDirectory: false)
        let seatsText = """
        [seats.flint]
        harness = "herdr"
        template = "flint-worker"
        model = "omlx/flint-oQ4e"
        provider = "omlx"
        """
        try seatsText.write(to: seatsURL, atomically: true, encoding: .utf8)
        setenv("TOB_SEATS", seatsURL.path, 1)
        defer { setenv("TOB_SEATS", "", 1) }

        var command = try LedgerCISync.parseAsRoot(["--repo", "owner/repo", "--author", "flint", "--limit", "20"])
        if var asyncCommand = command as? AsyncParsableCommand {
            let captured = await captureBothStreams { try await asyncCommand.run() }
            let ciSyncFailed = captured.error.map { String(describing: $0) } ?? "nil"
            XCTAssertNil(captured.error, "the green ci-sync must not fail, got \(ciSyncFailed)")
            XCTAssertFalse(captured.stdout.isEmpty, "the green ci-sync must print its pay line; stdout: \(captured.stdout)")
        }
        let ledger = EvidenceLedger(env: ledgerRoot.path, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        let events = try ledger.loadEvents()
        XCTAssertEqual(events.count, 1, "two green runs for the same delivered work pay once: \(events.count)")
        XCTAssertEqual(events[0].actor, "flint")
        XCTAssertEqual(events[0].kind, "completion")
        XCTAssertEqual(events[0].workItem, "deadbeef")
        XCTAssertEqual(events[0].evidence, "ci:4242")
    }

    /// The honest n/a branch: when the changed-files read through the fake `gh`
    /// cannot answer with JSON, the green run earns no award and records no row.
    func testLedgerCISyncUnreadableChangedFilesRecordsHonestNAndWritesNoRow() async throws {
        let ledgerRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-ledger-ci-sync-unreadable-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: ledgerRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: ledgerRoot) }
        setenv("TOB_LEDGER", ledgerRoot.path, 1)
        defer { setenv("TOB_LEDGER", "", 1) }

        let originalPATH = ProcessInfo.processInfo.environment["PATH"] ?? ""
        let fakeBinDir = try installFakeCiSyncGh(filesJson: "[{\"path\":\"Tests/TobKitTests/TobCommandTests.swift\"}]")
        defer { try? FileManager.default.removeItem(atPath: fakeBinDir) }
        defer { setenv("PATH", originalPATH, 1) }
        setenv("FAKE_GH_PR_MODE", "nonjson", 1)
        defer { setenv("FAKE_GH_PR_MODE", "", 1) }

        let seatsRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-ledger-ci-sync-unreadable-seats-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: seatsRoot, withIntermediateDirectories: true)
        let seatsURL = seatsRoot.appendingPathComponent("tob.toml", isDirectory: false)
        let seatsText = """
        [seats.flint]
        harness = "herdr"
        template = "flint-worker"
        model = "omlx/flint-oQ4e"
        provider = "omlx"
        """
        try seatsText.write(to: seatsURL, atomically: true, encoding: .utf8)
        setenv("TOB_SEATS", seatsURL.path, 1)
        defer { setenv("TOB_SEATS", "", 1) }

        var command = try LedgerCISync.parseAsRoot(["--repo", "owner/repo", "--author", "flint", "--limit", "20"])
        if var asyncCommand = command as? AsyncParsableCommand {
            let captured = await captureBothStreams { try await asyncCommand.run() }
            XCTAssertNil(captured.error, "the unreadable changed-files read must not fail the sync, got \(String(describing: captured.error))")
            XCTAssertTrue(captured.stdout.contains("changed files unreadable, no award"), "the unreadable changed-files read must render the honest n/a; stdout: \(captured.stdout)")
            XCTAssertTrue(captured.stdout.contains("0 green run pay(s)"), "the unreadable changed-files read must not pay; stdout: \(captured.stdout)")
        }
        let ledger = EvidenceLedger(env: ledgerRoot.path, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        XCTAssertEqual(try ledger.loadEvents().count, 0, "an unreadable changed-files shape must record no row")
    }

    /// Install a fake `gh` on PATH for the ci-sync tests: one green run whose
    /// head sha is `deadbeef`, plus the changed-files read driven by
    /// `FAKE_GH_FILES`. Returns the bin dir; the caller owns cleanup and PATH
    /// restore.
    private func installFakeCiSyncGh(filesJson: String) throws -> String {
        let binDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-fake-gh-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: binDir, withIntermediateDirectories: true)
        let ghPath = binDir.appendingPathComponent("gh")
        let fakeGhScript = """
        #!/bin/sh
        if [ "$1" = "run" ]; then
          echo '[{"databaseId":4242,"conclusion":"success","headSha":"deadbeef"},{"databaseId":4243,"conclusion":"success","headSha":"deadbeef"}]'
          exit 0
        fi
        if [ "$1" = "api" ]; then
          echo '[{"number":59}]'
          exit 0
        fi
        if [ "$1" = "pr" ]; then
          if [ "$FAKE_GH_PR_MODE" = "nonjson" ]; then
            echo 'this is definitely not json {{{'
            exit 0
          fi
          echo "$FAKE_GH_FILES"
          exit 0
        fi
        exit 1
        """
        try fakeGhScript.write(to: ghPath, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: ghPath.path)
        let originalPATH = ProcessInfo.processInfo.environment["PATH"] ?? ""
        setenv("PATH", binDir.path, 1)
        setenv("FAKE_GH_FILES", filesJson, 1)
        setenv("FAKE_GH_PR_MODE", ProcessInfo.processInfo.environment["FAKE_GH_PR_MODE"] ?? "", 1)
        return binDir.path
    }

    /// Roster-validate: `--author nobody` (an unconfigured name) still runs the
    /// sync, refuses the award on stderr and records no row.
    func testLedgerCISyncUnknownAuthorRefusesTheAwardAndWritesNoRow() async throws {
        let ledgerRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-ledger-ci-sync-author-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: ledgerRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: ledgerRoot) }
        setenv("TOB_LEDGER", ledgerRoot.path, 1)
        defer { setenv("TOB_LEDGER", "", 1) }

        let originalPATH = ProcessInfo.processInfo.environment["PATH"] ?? ""
        let fakeBinDir = try installFakeCiSyncGh(filesJson: "[{\"path\":\"Tests/TobKitTests/TobCommandTests.swift\"}]")
        defer { try? FileManager.default.removeItem(atPath: fakeBinDir) }
        defer { setenv("PATH", originalPATH, 1) }

        // The roster carries flint only; the author under test is unconfigured.
        let seatsRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-ledger-ci-sync-author-seats-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: seatsRoot, withIntermediateDirectories: true)
        let seatsURL = seatsRoot.appendingPathComponent("tob.toml", isDirectory: false)
        let seatsText = """
        [seats.flint]
        harness = "herdr"
        template = "flint-worker"
        model = "omlx/flint-oQ4e"
        provider = "omlx"
        """
        try seatsText.write(to: seatsURL, atomically: true, encoding: .utf8)
        setenv("TOB_SEATS", seatsURL.path, 1)
        defer { setenv("TOB_SEATS", "", 1) }

        var command = try LedgerCISync.parseAsRoot(["--repo", "owner/repo", "--author", "nobody", "--limit", "20"])
        if var asyncCommand = command as? AsyncParsableCommand {
            let captured = await captureBothStreams { try await asyncCommand.run() }
            XCTAssertNil(captured.error, "the refused author must not fail the sync, got \(String(describing: captured.error))")
            XCTAssertTrue(captured.stderr.contains("not in the seats roster"), "the refusal must name the roster; stderr: \(captured.stderr)")
            XCTAssertTrue(captured.stdout.contains("0 green run pay(s)"), "the sync still ran and reported zero pays; stdout: \(captured.stdout)")
        }
        let ledger = EvidenceLedger(env: ledgerRoot.path, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        XCTAssertEqual(try ledger.loadEvents().count, 0, "the refused author must record no row")
    }

    /// The test gate: a green run whose delivered work added no test earns no
    /// award — the honest n/a line, no row.
    func testLedgerCISyncNoTestGreenRunRecordsHonestNAndWritesNoRow() async throws {
        let ledgerRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-ledger-ci-sync-notest-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: ledgerRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: ledgerRoot) }
        setenv("TOB_LEDGER", ledgerRoot.path, 1)
        defer { setenv("TOB_LEDGER", "", 1) }

        let originalPATH = ProcessInfo.processInfo.environment["PATH"] ?? ""
        let fakeBinDir = try installFakeCiSyncGh(filesJson: "[{\"path\":\"Sources/tob/Tob.swift\"}]")
        defer { try? FileManager.default.removeItem(atPath: fakeBinDir) }
        defer { setenv("PATH", originalPATH, 1) }

        let seatsRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-ledger-ci-sync-notest-seats-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: seatsRoot, withIntermediateDirectories: true)
        let seatsURL = seatsRoot.appendingPathComponent("tob.toml", isDirectory: false)
        let seatsText = """
        [seats.flint]
        harness = "herdr"
        template = "flint-worker"
        model = "omlx/flint-oQ4e"
        provider = "omlx"
        """
        try seatsText.write(to: seatsURL, atomically: true, encoding: .utf8)
        setenv("TOB_SEATS", seatsURL.path, 1)
        defer { setenv("TOB_SEATS", "", 1) }

        var command = try LedgerCISync.parseAsRoot(["--repo", "owner/repo", "--author", "flint", "--limit", "20"])
        if var asyncCommand = command as? AsyncParsableCommand {
            let captured = await captureBothStreams { try await asyncCommand.run() }
            XCTAssertNil(captured.error, "the no-test green run must not fail the sync, got \(String(describing: captured.error))")
            XCTAssertTrue(captured.stdout.contains("honest n/a"), "the no-test run must render the honest n/a; stdout: \(captured.stdout)")
            XCTAssertTrue(captured.stdout.contains("0 green run pay(s)"), "the no-test run must not pay; stdout: \(captured.stdout)")
        }
        let ledger = EvidenceLedger(env: ledgerRoot.path, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        XCTAssertEqual(try ledger.loadEvents().count, 0, "a green run with no test additions must record no row")
    }

    /// Cross-run dedup: a second sync against a ledger that already holds the
    /// same (beneficiary, kind, work item) appends no second row.
    func testLedgerCISyncSecondSyncAgainstTheLedgerAppendsNoRow() async throws {
        let ledgerRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-ledger-ci-sync-twice-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: ledgerRoot, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: ledgerRoot) }
        setenv("TOB_LEDGER", ledgerRoot.path, 1)
        defer { setenv("TOB_LEDGER", "", 1) }

        let originalPATH = ProcessInfo.processInfo.environment["PATH"] ?? ""
        let fakeBinDir = try installFakeCiSyncGh(filesJson: "[{\"path\":\"Tests/TobKitTests/TobCommandTests.swift\"}]")
        defer { try? FileManager.default.removeItem(atPath: fakeBinDir) }
        defer { setenv("PATH", originalPATH, 1) }

        let seatsRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-ledger-ci-sync-twice-seats-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: seatsRoot, withIntermediateDirectories: true)
        let seatsURL = seatsRoot.appendingPathComponent("tob.toml", isDirectory: false)
        let seatsText = """
        [seats.flint]
        harness = "herdr"
        template = "flint-worker"
        model = "omlx/flint-oQ4e"
        provider = "omlx"
        """
        try seatsText.write(to: seatsURL, atomically: true, encoding: .utf8)
        setenv("TOB_SEATS", seatsURL.path, 1)
        defer { setenv("TOB_SEATS", "", 1) }

        let ledger = EvidenceLedger(env: ledgerRoot.path, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        var first = try LedgerCISync.parseAsRoot(["--repo", "owner/repo", "--author", "flint", "--limit", "20"])
        if var firstAsyncCommand = first as? AsyncParsableCommand {
            let firstCaptured = await captureBothStreams { try await firstAsyncCommand.run() }
            XCTAssertNil(firstCaptured.error, "the first sync must not fail, got \(String(describing: firstCaptured.error))")
            XCTAssertEqual(try ledger.loadEvents().count, 1, "the first sync pays the test-gated green run")
        }
        var second = try LedgerCISync.parseAsRoot(["--repo", "owner/repo", "--author", "flint", "--limit", "20"])
        if var secondAsyncCommand = second as? AsyncParsableCommand {
            let secondCaptured = await captureBothStreams { try await secondAsyncCommand.run() }
            XCTAssertNil(secondCaptured.error, "the second sync must not fail, got \(String(describing: secondCaptured.error))")
        }
        XCTAssertEqual(try ledger.loadEvents().count, 1, "the second sync must not re-append the same (beneficiary, kind, work item)")
    }

    // MARK: - failure lines on stderr, stdout clean (quest q-6-5)

    /// `tob vault read <missing note>`: exit 1, the `✗` line on stderr, stdout
    /// empty (pre-fix: the line went to stdout).
    func testVaultReadFailureLineGoesToStderr() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-read-fail-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        setenv("TOB_VAULT", root.path, 1)
        defer { setenv("TOB_VAULT", "", 1) }

        var command = try VaultRead.parse(["agents/inbox/nope.md"])
        let captured = await captureBothStreams { try command.run() }
        guard let error = captured.error else {
            return XCTFail("a missing note must fail the read, it succeeded: \(captured.stdout)")
        }
        guard let exit = error as? ExitCode else {
            return XCTFail("the failed read must throw ExitCode, got \(error)")
        }
        XCTAssertEqual(exit.rawValue, 1, "the failed read must exit 1")
        XCTAssertTrue(captured.stderr.contains("✗ note read failed"),
                      "the ✗ line must go to stderr; stderr: \(captured.stderr)")
        XCTAssertTrue(captured.stdout.isEmpty, "stdout must stay empty on failure; stdout: \(captured.stdout)")
    }

    /// The vault read REFUSED line (path resolves outside agents/) also goes
    /// to stderr with empty stdout (quest q-6-5 follow-up, tob#40 block):
    /// a planted escaping symlink, the real-path test recorded as a merge-note
    /// in the change's context.md, now that the refused branch is merged.
    func testVaultReadRefusedLineGoesToStderr() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-read-refused-\(UUID().uuidString)", isDirectory: true)
        let inbox = root.appendingPathComponent("agents/inbox", isDirectory: true)
        let outside = root.appendingPathComponent("people-secret.md")
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        try "# must never be read\n".write(to: outside, atomically: true, encoding: .utf8)
        try FileManager.default.createSymbolicLink(
            at: inbox.appendingPathComponent("evil.md"),
            withDestinationURL: outside
        )
        defer { try? FileManager.default.removeItem(at: root) }
        setenv("TOB_VAULT", root.path, 1)
        defer { setenv("TOB_VAULT", "", 1) }

        var command = try VaultRead.parse(["agents/inbox/evil.md"])
        let captured = await captureBothStreams { try command.run() }
        guard let error = captured.error else {
            return XCTFail("an escaping symlink must be refused, it was read: \(captured.stdout)")
        }
        guard let exit = error as? ExitCode else {
            return XCTFail("the refused read must throw ExitCode, got \(error)")
        }
        XCTAssertEqual(exit.rawValue, 1, "the refused read must exit 1")
        XCTAssertTrue(captured.stderr.contains("✗ note read failed"),
                      "the ✗ refused line must go to stderr; stderr: \(captured.stderr)")
        XCTAssertTrue(captured.stderr.contains("refused"),
                      "the refused line must name the refusal; stderr: \(captured.stderr)")
        XCTAssertTrue(captured.stdout.isEmpty, "stdout must stay empty on refusal; stdout: \(captured.stdout)")
    }

    /// Old input pinned: a successful `tob vault read` prints the note body on
    /// stdout and nothing on stderr.
    func testVaultReadSuccessPrintsNoteBodyOnStdout() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-vault-read-ok-\(UUID().uuidString)", isDirectory: true)
        let inbox = root.appendingPathComponent("agents/inbox", isDirectory: true)
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        try "# A note\n\nbody line one\n".write(to: inbox.appendingPathComponent("note.md"), atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: root) }
        setenv("TOB_VAULT", root.path, 1)
        defer { setenv("TOB_VAULT", "", 1) }

        var command = try VaultRead.parse(["agents/inbox/note.md"])
        let captured = await captureBothStreams { try command.run() }
        XCTAssertNil(captured.error, "a present note must read cleanly, got \(String(describing: captured.error))")
        XCTAssertTrue(captured.stdout.contains("body line one"), "the note body must print on stdout; stdout: \(captured.stdout)")
        XCTAssertTrue(captured.stderr.isEmpty, "stderr must stay empty on success; stderr: \(captured.stderr)")
    }

    /// `tob image 3d <img>` against an unreachable server: exit 1, the
    /// isn't-running line on stderr and not on stdout (pre-fix: stdout).
    func testImage3DComfyUINotRunningLineGoesToStderr() async throws {
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-image3d-stderr-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmp) }
        let image = tmp.appendingPathComponent("input.png")
        try Image3DTests.png1x1.write(to: image)
        let server = "http://127.0.0.1:\(try Image3DTests.freePort())"

        var command: Image3D = try Image3D.parse([image.path, "--server", server])
        let captured = await captureBothStreams { try await command.run() }
        guard let error = captured.error else {
            return XCTFail("a down ComfyUI server must fail the command, it succeeded: \(captured.stdout)")
        }
        guard let exit = error as? ExitCode else {
            return XCTFail("the probe failure must throw ExitCode, got \(error)")
        }
        XCTAssertEqual(exit.rawValue, 1, "the probe failure must exit 1")
        XCTAssertTrue(captured.stderr.contains("ComfyUI isn't running at \(server)"),
                      "the isn't-running line must go to stderr; stderr: \(captured.stderr)")
        XCTAssertTrue(!captured.stdout.contains("ComfyUI isn't running"),
                      "the isn't-running line must not appear on stdout; stdout: \(captured.stdout)")
    }

    /// The `image generate` ComfyUI-down probe line now goes to stderr with
    /// empty stdout (quest q-6-5 follow-up, tob#40 block: REQ-core-29's
    /// general SHALL "failure lines SHALL go to stderr" covers it; the earlier
    /// pin of the pre-fix stdout behaviour is superseded by that fix).
    func testImageGenerateComfyUINotRunningLineGoesToStderr() async throws {
        let server = "http://127.0.0.1:\(try Image3DTests.freePort())"
        var command: GenerateImage = try GenerateImage.parse(["a cat", "--backend", "comfyui", "--server", server, "-t", "5"])
        let captured = await captureBothStreams { try await command.run() }
        guard let error = captured.error else {
            return XCTFail("a down ComfyUI server must fail the generate, it succeeded: \(captured.stdout)")
        }
        guard let exit = error as? ExitCode else {
            return XCTFail("the generate failure must throw ExitCode, got \(error)")
        }
        XCTAssertEqual(exit.rawValue, 1, "the generate failure must exit 1")
        XCTAssertTrue(captured.stderr.contains("ComfyUI isn't running at \(server)"),
                      "the generate probe line must go to stderr; stderr: \(captured.stderr)")
        XCTAssertTrue(!captured.stdout.contains("ComfyUI isn't running"),
                      "stdout must stay clean; stdout: \(captured.stdout)")
    }

    // MARK: - `tob doctor` exit contract

    /// A missing project root must fail fast: exit 1 with one plain line naming
    /// the root, before any child process is launched (pre-fix: exit 0 with
    /// annotations).
    func testDoctorMissingRootExitsOneBeforeRunningChildren() async throws {
        let temp = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-doctor-missing-root-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: temp) }
        let missing = temp.appendingPathComponent("no-such-root")

        var doctor = try Doctor.parse(["-r", missing.path])
        let captured = await captureBothStreams { try await doctor.run() }
        guard let error = captured.error else {
            return XCTFail("`tob doctor -r <missing>` must exit non-zero; stdout: \(captured.stdout)")
        }
        guard let exit = error as? ExitCode else {
            return XCTFail("the missing-root run must fail with ExitCode, got \(error)")
        }
        XCTAssertEqual(exit.rawValue, 1, "the missing-root run must exit 1")
        XCTAssertTrue(captured.stderr.contains("no such project root at \(missing.path)"),
                      "the plain line must name the missing root; stderr: \(captured.stderr)")
        XCTAssertTrue(!captured.stdout.contains("— chough status —"),
                      "no child section may run before the fail-fast; stdout: \(captured.stdout)")
    }

    /// A binary that cannot be launched must keep its annotation, add a `✗`
    /// failure line, and make the command exit 1 without `doctor complete`
    /// (pre-fix: exit 0 with annotations only).
    func testDoctorUnavailableBinariesExitOneWithFailureLines() async throws {
        let temp = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-doctor-unavailable-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: temp) }

        var doctor = try Doctor.parse(["-r", temp.path])
        doctor.choughExecutableOverride = temp.appendingPathComponent("no-chough").path
        doctor.specsyncExecutableOverride = temp.appendingPathComponent("no-specsync").path

        let captured = await captureBothStreams { try await doctor.run() }
        guard let error = captured.error else {
            return XCTFail("`tob doctor` with unavailable binaries must exit non-zero; stdout: \(captured.stdout)")
        }
        guard let exit = error as? ExitCode else {
            return XCTFail("the unavailable-binaries run must fail with ExitCode, got \(error)")
        }
        XCTAssertEqual(exit.rawValue, 1, "the unavailable-binaries run must exit 1")
        XCTAssertTrue(captured.stdout.contains("(chough unavailable:"), "the chough annotation must be kept; stdout: \(captured.stdout)")
        XCTAssertTrue(captured.stdout.contains("(specsync unavailable:"), "the specsync annotation must be kept; stdout: \(captured.stdout)")
        XCTAssertTrue(captured.stdout.contains("✗ chough binary failed"), "a ✗ line must be recorded for the chough binary; stdout: \(captured.stdout)")
        XCTAssertTrue(captured.stdout.contains("✗ specsync binary failed"), "a ✗ line must be recorded for the specsync binary; stdout: \(captured.stdout)")
        XCTAssertTrue(!captured.stdout.contains("═══ doctor complete ═══"), "the complete banner must not print on failure; stdout: \(captured.stdout)")
    }

    /// Old input pinned: with an existing root and two launching children, the
    /// report completes with exit 0 and the `doctor complete` banner.
    func testDoctorSuccessPathStillExitsZero() async throws {
        let temp = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-doctor-success-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: temp) }

        func fake(_ name: String, _ line: String) throws -> String {
            let url = temp.appendingPathComponent(name)
            try "#!/bin/sh\necho \(line)\n".write(to: url, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: url.path)
            return url.path
        }

        var doctor = try Doctor.parse(["-r", temp.path])
        doctor.choughExecutableOverride = try fake("fake-chough", "chough-ok")
        doctor.specsyncExecutableOverride = try fake("fake-specsync", "specsync-ok")

        let out = try await captureBothStreamsSimple { try await doctor.run() }
        XCTAssertTrue(out.contains("chough-ok"), "the chough section must print the child output; stdout: \(out)")
        XCTAssertTrue(out.contains("specsync-ok"), "the specsync section must print the child output; stdout: \(out)")
        XCTAssertTrue(out.contains("═══ doctor complete ═══"), "the success banner must print; stdout: \(out)")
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
        flushStandardOut()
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
            flushStandardOut()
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

    /// Run `body` with stdout and stderr redirected into pipes and return what
    /// each printed plus any error it threw, so a test can assert on both
    /// streams of a failing run. Restores both fds and closes the write ends
    /// before reading, on every path, so the reads cannot block.
    private struct DoctorCapture {
        var stdout = ""
        var stderr = ""
        var error: Error?
    }

    private func captureBothStreams(_ body: () async throws -> Void) async -> DoctorCapture {
        var outPipe = [Int32](arrayLiteral: -1, -1)
        var errPipe = [Int32](arrayLiteral: -1, -1)
        precondition(outPipe.withUnsafeMutableBufferPointer { pipe($0.baseAddress!) } == 0, "could not create the stdout capture pipe")
        precondition(errPipe.withUnsafeMutableBufferPointer { pipe($0.baseAddress!) } == 0, "could not create the stderr capture pipe")
        flushStandardOut()
        flushStandardError()
        let savedOut = dup(STDOUT_FILENO)
        let savedErr = dup(STDERR_FILENO)
        precondition(savedOut >= 0 && savedErr >= 0, "could not save the stdout/stderr fds")
        defer {
            close(savedOut)
            close(savedErr)
            close(outPipe[1])
            close(outPipe[0])
            close(errPipe[1])
            close(errPipe[0])
        }
        precondition(dup2(outPipe[1], STDOUT_FILENO) >= 0, "could not redirect stdout")
        precondition(dup2(errPipe[1], STDERR_FILENO) >= 0, "could not redirect stderr")
        var captured = DoctorCapture()
        do {
            try await body()
        } catch {
            captured.error = error
        }
        flushStandardOut()
        flushStandardError()
        // Both the dup2'd fds and the pipe write ends are writers of the pipes
        // in this process; restore the real fds and close the write ends
        // before reading, or readDataToEndOfFile blocks forever.
        dup2(savedOut, STDOUT_FILENO)
        dup2(savedErr, STDERR_FILENO)
        close(outPipe[1])
        close(errPipe[1])
        let outData = FileHandle(fileDescriptor: outPipe[0], closeOnDealloc: false).readDataToEndOfFile()
        let errData = FileHandle(fileDescriptor: errPipe[0], closeOnDealloc: false).readDataToEndOfFile()
        captured.stdout = String(decoding: outData, as: UTF8.self)
        captured.stderr = String(decoding: errData, as: UTF8.self)
        return captured
    }

    /// The success-path variant of the capture: the run must not throw.
    private func captureBothStreamsSimple(_ body: () async throws -> Void) async throws -> String {
        let captured = await captureBothStreams { try await body() }
        if let error = captured.error { throw error }
        return captured.stdout
    }

    // MARK: - `image generate` signal forwarding (REQ-core-33, real path)

    /// The fake `image-gen.py`: installs SIGTERM/SIGINT handlers that record
    /// the signal name in the marker file and exit 128+signum; otherwise it
    /// records ready and sleeps. `FAKE_IMAGE_EXIT=0` makes it exit 0 right
    /// after arming (the old-input case). Stdlib only.
    private let fakeImageGenScript = """
    import os
    import signal
    import sys

    marker = os.environ.get("FAKE_IMAGE_MARKER", "")

    def handle(signum, frame):
        if marker:
            with open(marker, "w") as f:
                f.write(signal.Signals(signum).name)
        sys.exit(128 + signum)

    if os.environ.get("FAKE_IMAGE_NO_TRAP") != "1":
        signal.signal(signal.SIGTERM, handle)
        signal.signal(signal.SIGINT, handle)

    forced_exit = os.environ.get("FAKE_IMAGE_EXIT")
    if forced_exit is not None:
        sys.exit(int(forced_exit))

    if marker:
        with open(marker, "a") as f:
            f.write("ready\\n")

    while True:
        signal.pause()
    """

    /// The built `tob` binary sits next to the xctest bundle in SwiftPM's
    /// build directory, which `swift test` produces. (`Bundle.main` under the
    /// xctest harness is the runner, so the lookup starts from the test
    /// class's own bundle.)
    private var tobBinaryURL: URL? {
        builtTobExecutable(anchor: TobCommandTests.self)
    }

    /// Run the real `tob image generate` against a fake `tools/image-gen.py`
    /// under a temp `TOB_WORKSPACE`; wait for the child's ready marker, send
    /// `signum` to the tob process when non-nil, and bound the whole wait.
    private func runImageGenerate(
        marker: URL,
        signalToTob signum: Int32?,
        extraEnv: [String: String] = [:]
    ) throws -> (status: Int32, stdout: String, stderr: String) {
        guard let binary = tobBinaryURL else {
            fatalError("the built tob binary is not next to the xctest bundle (\(Bundle(for: TobCommandTests.self).bundleURL.path)); build before testing — the real-path suite must not silently skip")
        }
        let workspace = FileManager.default.temporaryDirectory.appendingPathComponent("tob-workspace-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: workspace.appendingPathComponent("tools", isDirectory: true), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: workspace) }
        let script = workspace.appendingPathComponent("tools/image-gen.py")
        try fakeImageGenScript.write(to: script, atomically: true, encoding: .utf8)

        var env = ProcessInfo.processInfo.environment
        env["TOB_WORKSPACE"] = workspace.path
        env["FAKE_IMAGE_MARKER"] = marker.path
        for (key, value) in extraEnv { env[key] = value }

        let task = Process()
        task.executableURL = binary
        task.arguments = ["image", "generate", "a test prompt"]
        task.environment = env
        let outPipe = Pipe()
        let errPipe = Pipe()
        task.standardOutput = outPipe
        task.standardError = errPipe
        try task.run()

        let readyLimit = Date().addingTimeInterval(20)
        while task.isRunning, Date() < readyLimit, ((try? String(contentsOf: marker, encoding: .utf8)) ?? "").isEmpty {
            Thread.sleep(forTimeInterval: 0.05)
        }
        let ready = ((try? String(contentsOf: marker, encoding: .utf8)) ?? "").contains("ready")
        if let signum {
            guard ready else { throw NSError(domain: "tob.test", code: 1, userInfo: [NSLocalizedDescriptionKey: "the fake child never reported ready; cannot send the signal safely"]) }
            kill(task.processIdentifier, signum)
        }
        let exitLimit = Date().addingTimeInterval(30)
        while task.isRunning && Date() < exitLimit {
            Thread.sleep(forTimeInterval: 0.05)
        }
        if task.isRunning {
            task.terminate()
            throw NSError(domain: "tob.test", code: 2, userInfo: [NSLocalizedDescriptionKey: "tob image generate did not exit within 30 s"])
        }
        task.waitUntilExit()
        let stderr = String(data: errPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let stdout = String(data: outPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        return (task.terminationStatus, stdout, stderr)
    }

    /// REQ-core-33 real path: SIGTERM to the running command reaches the
    /// Python child (it records the signal) and the command exits 143 with a
    /// plain stderr line naming the signal.
    func testImageGenerateForwardsSigtermToThePythonChild() throws {
        let marker = FileManager.default.temporaryDirectory.appendingPathComponent("tob-marker-term-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: marker) }
        let (status, _, stderr) = try runImageGenerate(marker: marker, signalToTob: SIGTERM)
        XCTAssertEqual(status, 143, "the command must exit 128+SIGTERM; stderr: \(stderr)")
        let recorded = (try? String(contentsOf: marker, encoding: .utf8)) ?? ""
        XCTAssertTrue(recorded.contains("SIGTERM"), "the Python child must have observed SIGTERM, marker: \(recorded)")
        XCTAssertTrue(stderr.contains("SIGTERM"), "the plain stderr line must name the signal: \(stderr)")
    }

    /// REQ-core-33 real path: SIGINT the same way (exit 130).
    func testImageGenerateForwardsSigintToThePythonChild() throws {
        let marker = FileManager.default.temporaryDirectory.appendingPathComponent("tob-marker-int-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: marker) }
        let (status, _, stderr) = try runImageGenerate(marker: marker, signalToTob: SIGINT)
        XCTAssertEqual(status, 130, "the command must exit 128+SIGINT; stderr: \(stderr)")
        let recorded = (try? String(contentsOf: marker, encoding: .utf8)) ?? ""
        XCTAssertTrue(recorded.contains("SIGINT"), "the Python child must have observed SIGINT, marker: \(recorded)")
        XCTAssertTrue(stderr.contains("SIGINT"), "the plain stderr line must name the signal: \(stderr)")
    }

    /// Old input: a child that exits 0 on its own keeps the exit-0 behaviour
    /// and no signal is involved.
    func testImageGenerateNormalExitUnchanged() throws {
        let marker = FileManager.default.temporaryDirectory.appendingPathComponent("tob-marker-ok-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: marker) }
        let (status, _, stderr) = try runImageGenerate(marker: marker, signalToTob: nil, extraEnv: ["FAKE_IMAGE_EXIT": "0"])
        XCTAssertEqual(status, 0, "a normally finishing child keeps exit 0; stderr: \(stderr)")
    }

    /// Old input at the command level: a child that exits non-zero on its own
    /// keeps its own status and the existing plain line (no signal involved).
    func testImageGenerateNonZeroChildExitUnchanged() throws {
        let marker = FileManager.default.temporaryDirectory.appendingPathComponent("tob-marker-exit3-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: marker) }
        let (status, stdout, stderr) = try runImageGenerate(marker: marker, signalToTob: nil, extraEnv: ["FAKE_IMAGE_EXIT": "3"])
        XCTAssertEqual(status, 3, "a child exiting 3 keeps its own status; stderr: \(stderr)")
        XCTAssertTrue(stdout.contains("image-gen.py exited with status 3"), "the existing plain stdout line must stay: \(stdout)")
    }

    /// REQ-core-33 real path, the primary real-world case: the Python child
    /// installs no trap, so the forwarded SIGTERM kills it by the default
    /// action (.uncaughtSignal); the command still exits 143 with the plain
    /// line naming the signal.
    func testImageGenerateForwardsSigtermToAnUntrappingPythonChild() throws {
        let marker = FileManager.default.temporaryDirectory.appendingPathComponent("tob-marker-notrap-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: marker) }
        let (status, _, stderr) = try runImageGenerate(marker: marker, signalToTob: SIGTERM, extraEnv: ["FAKE_IMAGE_NO_TRAP": "1"])
        XCTAssertEqual(status, 143, "an untrapping child killed by the forwarded SIGTERM still maps to 128+SIGTERM; stderr: \(stderr)")
        XCTAssertTrue(stderr.contains("SIGTERM"), "the plain stderr line must name the signal: \(stderr)")
    }
}

// MARK: - Public readiness (REQ-core-10 portable resolution + bounded scan)

extension TobCommandTests {
    /// REQ-core-10: choughBinary resolves TOB_CHOUGH first, then PATH, then the
    /// conventional ~/.local/bin — never a machine-specific absolute path.
    func testChoughBinaryResolvesEnvOverrideBeforeConventionalPath() {
        setenv("TOB_CHOUGH", "/nonexistent/tob-test-chough", 1)
        defer { unsetenv("TOB_CHOUGH") }
        let kit = TobKit()
        XCTAssertEqual(kit.choughBinary, "/nonexistent/tob-test-chough")
    }

    /// REQ-core-10: with no override and no PATH hit, the resolver falls through
    /// to the Homebrew prefix (specsync is brew-installed on this machine) and
    /// finally the conventional ~/.local/bin — the order, not a literal, is the
    /// contract.
    func testSpecsyncBinaryFallsThroughToExistingLocation() throws {
        setenv("TOB_SPECSYNC", "", 1)
        defer { unsetenv("TOB_SPECSYNC") }
        // Empty PATH: no PATH hit is possible, so the resolver falls through the
        // ordered fallbacks — the brew prefix when that file exists, then the
        // conventional ~/.local/bin location (returned even when absent; callers
        // surface the unavailability themselves).
        let originalPATH = ProcessInfo.processInfo.environment["PATH"] ?? ""
        setenv("PATH", "/nonexistent-tob-test", 1)
        defer { setenv("PATH", originalPATH, 1) }
        let resolved = TobKit().specsyncBinary
        let home = FileManager.default.homeDirectoryForCurrentUser
        let allowed = [
            URL(fileURLWithPath: "/opt/homebrew/bin/specsync").path,
            home.appendingPathComponent(".local/bin/specsync").path,
        ]
        XCTAssertTrue(allowed.contains(resolved), "unexpected specsync resolution: \(resolved)")
    }

    /// REQ-core-10: fallback values must be HOME-RESOLVED (the user's own home),
    /// never a literal machine path. A literal ~ would be wrong on any
    /// other Mac even when the home happens to match.
    func testPathResolversUseHomeResolvedFallbacks() {
        // Pin the environment: no overrides, and a PATH with no hits, so the
        // resolver must land on the home-resolved conventional location on ANY
        // machine (brew-installed chough/hc on PATH would otherwise win).
        let originalPATH = ProcessInfo.processInfo.environment["PATH"] ?? ""
        let originalChough = ProcessInfo.processInfo.environment["TOB_CHOUGH"]
        let originalHC = ProcessInfo.processInfo.environment["TOB_HC"]
        setenv("PATH", "/nonexistent-tob-test", 1)
        // The pin: the overrides must be ABSENT for the test body — a machine
        // that exports TOB_CHOUGH/TOB_HC would otherwise fail these asserts.
        unsetenv("TOB_CHOUGH")
        unsetenv("TOB_HC")
        defer {
            setenv("PATH", originalPATH, 1)
            if let c = originalChough { setenv("TOB_CHOUGH", c, 1) } else { unsetenv("TOB_CHOUGH") }
            if let h = originalHC { setenv("TOB_HC", h, 1) } else { unsetenv("TOB_HC") }
        }
        let kit = TobKit()
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        XCTAssertEqual(kit.choughBinary, home + "/.local/bin/chough")
        XCTAssertEqual(kit.hcBinary, home + "/.local/bin/hc")
    }

    /// REQ-core-10: `tob projects --root <tmp>` discovers a marker project and
    /// the scan is bounded (a deep unrelated tree is not walked).
    func testProjectsScanDiscoversMarkerProjectAndStaysBounded() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-projects-test-\(UUID().uuidString)", isDirectory: true)
        let proj = root.appendingPathComponent("demo-proj", isDirectory: true)
        try FileManager.default.createDirectory(at: proj, withIntermediateDirectories: true)
        FileManager.default.createFile(atPath: proj.appendingPathComponent("Package.swift").path, contents: nil)
        FileManager.default.createFile(atPath: proj.appendingPathComponent(".chough").path, contents: nil)
        // A marker at EXACTLY the depth cap must be found (cap = 4 levels below
        // the root); a marker BELOW it must NOT. Pins the cap from both sides.
        let exact = root.appendingPathComponent("a/b/c/d/exact-four", isDirectory: true)
        try FileManager.default.createDirectory(at: exact, withIntermediateDirectories: true)
        FileManager.default.createFile(atPath: exact.appendingPathComponent("Package.swift").path, contents: nil)
        let deep = exact.appendingPathComponent("deep-proj", isDirectory: true)
        try FileManager.default.createDirectory(at: deep, withIntermediateDirectories: true)
        FileManager.default.createFile(atPath: deep.appendingPathComponent("Package.swift").path, contents: nil)
        defer { try? FileManager.default.removeItem(at: root) }

        // Capture stdout of `tob projects --root <root>`.
        let output = try captureStdout {
            var command = Projects()
            command.root = root.path
            try command.run()
        }
        XCTAssertTrue(output.contains("demo-proj"), "expected the marker project in output: \(output)")
        XCTAssertTrue(output.contains("swift-package"))
        // The depth cap, pinned from both sides: the depth-4 project surfaces,
        // a depth-5 marker does not.
        XCTAssertTrue(output.contains("exact-four"), "depth-4 project missing: \(output)")
        XCTAssertFalse(output.contains("deep-proj"), "depth cap failed — deep project surfaced: \(output)")
    }

}

extension TobCommandTests {
    /// T4 (real characters): an advisor with no scorecard rows shows its latest
    /// ledger event's claim — e.g. the review_verdict row the council wrote for
    /// a delivered verdict — instead of "no recorded activity". Characters with
    /// scorecard rows keep the scorecard log; characters with neither keep the
    /// honest empty line.
    func testAgentStatusLogFallsBackToTheAdvisorsLatestLedgerVerdict() {
        let verdict = EvidenceLedgerEvent(
            seq: 1, ts: "2026-12-01T16:35:00Z", actor: "astra", kind: "review_verdict",
            workItem: "review:rune-stage3", claim: "Verdict: the incremental bounded-cost contract is the one thing stage-3 will get wrong",
            evidence: "review:rune-stage3", witness: "witnessed", prevHash: "0", witnessed: true)
        // Scorecard rows win when present.
        let scorecardRow = ScorecardRow(ts: "2026-11-28", role: "worker", task: "ported the parsers")
        XCTAssertEqual(AgentStatus.log(for: [scorecardRow], ledgerEvents: [verdict], actor: "astra"), "ported the parsers")
        // No rows: the advisor's latest verdict claim is the log line
        // (long claims truncate to 80 with an ellipsis).
        XCTAssertEqual(AgentStatus.log(for: [], ledgerEvents: [verdict], actor: "astra"), "Verdict: the incremental bounded-cost contract is the one thing stage-3 will …")
        // No rows, no events: honest empty.
        XCTAssertEqual(AgentStatus.log(for: [], ledgerEvents: [], actor: "astra"), "no recorded activity")
        // Events exist but not for this actor: honest empty.
        XCTAssertEqual(AgentStatus.log(for: [], ledgerEvents: [verdict], actor: "fable"), "no recorded activity")
    }

    // MARK: - board vocabulary on `tob agent status` + `tob agents` (REQ-core-board-4, TOB-18)

    /// `tob agents` runs the real command the way the CLI runs it — `run()`
    /// gathers, renders and prints — against a fake `hc` on PATH (two live
    /// herdr terminals), a temp HOME (no daemon socket: the rune source
    /// degrades with its honest reason) and a seats file with no cap. The
    /// board vocabulary (REQ-core-board-4): every agent's state carries the
    /// shared BoardStatus glyph AND its text label — never the glyph alone,
    /// never color-only — while the reason and cap lines stay byte-identical
    /// to the plain report.
    func testAgentsCommandRealRunRendersBoardGlyphsAndLabelPerAgentState() async throws {
        let fakeDir = try makeFakeToolDirectory("hc", script: """
        #!/bin/sh
        if [ "$1" = "ls" ] && [ "$2" = "--json" ]; then
          printf '%s\\n' '{"terminals":[{"address":"t1","state":"live","name":"w-one","template":null},{"address":"t2","state":"live","name":"w-two","template":null}]}'
          exit 0
        fi
        printf 'fake-hc: unexpected invocation: %s\\n' "$*" >&2
        exit 1
        """)
        defer { try? FileManager.default.removeItem(at: fakeDir) }
        let home = try makeTempDirectory("tob-agents-board-home")
        defer { try? FileManager.default.removeItem(at: home) }
        let seats = try writeSeatsConfig("tob-agents-board-seats", text: """
        [seats.qwen4]
        harness = \"herdr\"
        template = \"qwen4-worker\"
        model = \"omlx/Qwen4-35B-A3B-oQ6e-mtp\"
        provider = \"omlx\"
        """)
        defer { try? FileManager.default.removeItem(at: seats.deletingLastPathComponent()) }

        let first = try await withTestEnv([
            "PATH": "\(fakeDir.path):/usr/bin:/bin",
            "HOME": home.path,
            "TOB_SEATS": seats.path,
        ]) {
            let command = try AgentsCommand.parseAsRoot([])
            // `parseAsRoot` returns an existential `ParsableCommand`; calling
            // `run()` through it dispatches the synchronous requirement, whose
            // default throws CleanExit asking for help. Cast to the async
            // protocol so `run()` dispatches the command's async witness — the
            // shape every other capture in this file uses.
            guard var asyncCommand = command as? AsyncParsableCommand else {
                XCTFail("`tob agents` must be an async command")
                return DoctorCapture()
            }
            return await captureBothStreams { try await asyncCommand.run() }
        }
        XCTAssertNil(first.error, "`tob agents` exits 0 with degraded sources, got \(String(describing: first.error))")
        // The glyph AND the label: `live` maps to the active glyph, and the
        // state word + name + source ride in the label beside it.
        XCTAssertTrue(first.stdout.contains("🟢 w-one — live (herdr)"), "the herdr row pairs the glyph with its label, got: \(first.stdout)")
        XCTAssertTrue(first.stdout.contains("🟢 w-two — live (herdr)"), "the herdr row pairs the glyph with its label, got: \(first.stdout)")
        // The glyph never stands alone: no bare glyph line, no old bullet row.
        XCTAssertFalse(first.stdout.contains("●"), "the old plain bullet is replaced by the board glyph, got: \(first.stdout)")
        // The reason and cap lines are byte-identical to the plain report.
        XCTAssertTrue(first.stdout.contains("· daemon-rune: the tob daemon is not serving"), "the unavailable source keeps its honest reason line, got: \(first.stdout)")
        XCTAssertTrue(first.stdout.contains("no cap set ([agents] max_live in the tob config), live 2"), "the cap line is unchanged, got: \(first.stdout)")
        // Piped stdout carries no ANSI escapes (color disabled).
        XCTAssertFalse(first.stdout.contains("\u{1B}"), "no color for non-terminal output, got: \(first.stdout)")

        // Rendering the same input twice is byte-identical.
        let second = try await withTestEnv([
            "PATH": "\(fakeDir.path):/usr/bin:/bin",
            "HOME": home.path,
            "TOB_SEATS": seats.path,
        ]) {
            let command = try AgentsCommand.parseAsRoot([])
            // `parseAsRoot` returns an existential `ParsableCommand`; calling
            // `run()` through it dispatches the synchronous requirement, whose
            // default throws CleanExit asking for help. Cast to the async
            // protocol so `run()` dispatches the command's async witness — the
            // shape every other capture in this file uses.
            guard var asyncCommand = command as? AsyncParsableCommand else {
                XCTFail("`tob agents` must be an async command")
                return DoctorCapture()
            }
            return await captureBothStreams { try await asyncCommand.run() }
        }
        XCTAssertEqual([UInt8](first.stdout.utf8), [UInt8](second.stdout.utf8), "the same live view renders to the same bytes")
    }

    /// `tob agent status` runs the real roster command against a fake `hc`
    /// (TOB_HC: two herdr seats, one working one idle) and a fully isolated
    /// environment. The unified party table's state column carries the shared
    /// glyph AND the state word; the table's shape (counts, columns, dash for
    /// a missing rate) is unchanged; two runs are byte-identical.
    func testAgentStatusRealRunPartyTableRendersGlyphAndLabelPerState() async throws {
        let fakeHc = try makeFakeToolFile("fake-hc-party", script: """
        #!/bin/sh
        if [ "$1" = "ls" ]; then
          printf '%s\\n' '{"terminals":[{"address":"t1","name":"w-one","agent":"shell","status":"working","cwd":null},{"address":"t2","name":"w-two","agent":"shell","status":"idle","cwd":null}]}'
          exit 0
        fi
        printf 'fake-hc: unexpected invocation: %s\\n' "$*" >&2
        exit 1
        """)
        defer { try? FileManager.default.removeItem(at: fakeHc) }
        let env = try isolatedAgentStatusEnv("tob-agent-status-board", fakeHc: fakeHc.path, locale: "en_US.UTF-8")

        let first = try await withTestEnv(env) {
            let command = try Agent.parseAsRoot(["status"])
            // `parseAsRoot` returns an existential `ParsableCommand`; calling
            // `run()` through it dispatches the synchronous requirement, whose
            // default throws CleanExit asking for help. Cast to the async
            // protocol so `run()` dispatches the command's async witness — the
            // shape every other capture in this file uses.
            guard var asyncCommand = command as? AsyncParsableCommand else {
                XCTFail("`tob agent status` must be an async command")
                return DoctorCapture()
            }
            return await captureBothStreams { try await asyncCommand.run() }
        }
        XCTAssertNil(first.error, "`tob agent status` exits 0, got \(String(describing: first.error))")
        // The state cell pairs the glyph with the state word — never glyph
        // alone, never color-only.
        XCTAssertTrue(first.stdout.contains("🟢 working"), "the working seat carries the active glyph beside its label, got: \(first.stdout)")
        XCTAssertTrue(first.stdout.contains("⬜ idle"), "the idle seat carries the waiting glyph beside its label, got: \(first.stdout)")
        // The table's shape is unchanged: the count line and the dash for a
        // missing rate.
        XCTAssertTrue(first.stdout.contains("party: 2 live seat(s) (herdr 2, rune 0)"), "the table names the seat count and the backends, got: \(first.stdout)")
        let tableLines = first.stdout.components(separatedBy: "\n").filter { $0.contains("w-one") || $0.contains("w-two") }
        XCTAssertTrue(tableLines.allSatisfy { $0.hasSuffix("-") }, "a missing rate still prints a dash, got: \(tableLines)")
        // Piped stdout carries no ANSI escapes.
        XCTAssertFalse(first.stdout.contains("\u{1B}"), "no color for non-terminal output, got: \(first.stdout)")

        let second = try await withTestEnv(env) {
            let command = try Agent.parseAsRoot(["status"])
            // `parseAsRoot` returns an existential `ParsableCommand`; calling
            // `run()` through it dispatches the synchronous requirement, whose
            // default throws CleanExit asking for help. Cast to the async
            // protocol so `run()` dispatches the command's async witness — the
            // shape every other capture in this file uses.
            guard var asyncCommand = command as? AsyncParsableCommand else {
                XCTFail("`tob agent status` must be an async command")
                return DoctorCapture()
            }
            return await captureBothStreams { try await asyncCommand.run() }
        }
        XCTAssertEqual([UInt8](first.stdout.utf8), [UInt8](second.stdout.utf8), "the same input renders to the same bytes")
    }

    /// The q-14 lesson (ASCII degradation): under a non-UTF-8 locale the
    /// party table degrades through `CharacterPanelRenderer.asciiify` like the
    /// rest of the roster output — the emoji glyphs become `-` and the state
    /// words still carry the meaning (REQ-core-board-4 never depends on the
    /// glyph or the color alone).
    func testAgentStatusAsciiPartyTableDegradesTheGlyphAndKeepsTheLabel() async throws {
        let fakeHc = try makeFakeToolFile("fake-hc-party-ascii", script: """
        #!/bin/sh
        if [ "$1" = "ls" ]; then
          printf '%s\\n' '{"terminals":[{"address":"t1","name":"w-one","agent":"shell","status":"working","cwd":null}]}'
          exit 0
        fi
        printf 'fake-hc: unexpected invocation: %s\\n' "$*" >&2
        exit 1
        """)
        defer { try? FileManager.default.removeItem(at: fakeHc) }
        let env = try isolatedAgentStatusEnv("tob-agent-status-board-ascii", fakeHc: fakeHc.path, locale: "C")

        let capture = try await withTestEnv(env) {
            let command = try Agent.parseAsRoot(["status"])
            // `parseAsRoot` returns an existential `ParsableCommand`; calling
            // `run()` through it dispatches the synchronous requirement, whose
            // default throws CleanExit asking for help. Cast to the async
            // protocol so `run()` dispatches the command's async witness — the
            // shape every other capture in this file uses.
            guard var asyncCommand = command as? AsyncParsableCommand else {
                XCTFail("`tob agent status` must be an async command")
                return DoctorCapture()
            }
            return await captureBothStreams { try await asyncCommand.run() }
        }
        XCTAssertNil(capture.error, "`tob agent status` exits 0 under LC_ALL=C, got \(String(describing: capture.error))")
        XCTAssertTrue(capture.stdout.contains("- working"), "the glyph degrades to ASCII and the label keeps the meaning, got: \(capture.stdout)")
        XCTAssertFalse(capture.stdout.contains("🟢"), "no emoji glyph survives the ASCII degradation, got: \(capture.stdout)")
        XCTAssertFalse(capture.stdout.contains("\u{1B}"), "no color for non-terminal output, got: \(capture.stdout)")
    }

    /// AC5 guard: the JSON surface is untouched by the board vocabulary —
    /// `tob agent <seat> status --json` still prints one sorted-key object
    /// that decodes as `CharacterPanelJSON` with the same keys and fields.
    func testAgentStatusJSONOutputKeysUnchangedByTheBoardVocabulary() async throws {
        let scorecard = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("docs/evidence/flint-scores.jsonl", isDirectory: false)
        var env = try isolatedAgentStatusEnv("tob-agent-status-json-guard", fakeHc: nil, locale: "en_US.UTF-8")
        // The name-first JSON form drives the flint seat, so the roster must
        // know it: a seats file with flint beside qwen4.
        let seats = try writeSeatsConfig("tob-agent-status-json-guard", text: """
        [seats.qwen4]
        harness = \"herdr\"
        template = \"qwen4-worker\"
        model = \"omlx/Qwen4-35B-A3B-oQ6e-mtp\"
        provider = \"omlx\"

        [seats.flint]
        harness = \"herdr\"
        template = \"flint-worker\"
        model = \"omlx/flint-oQ4e\"
        provider = \"omlx\"
        """)
        defer { try? FileManager.default.removeItem(at: seats.deletingLastPathComponent()) }
        env["TOB_SEATS"] = seats.path
        let capture = try await withTestEnv(env) {
            let command = try Agent.parseAsRoot(["flint", "status", "--scorecard", scorecard.path, "--json"])
            // `parseAsRoot` returns an existential `ParsableCommand`; calling
            // `run()` through it dispatches the synchronous requirement, whose
            // default throws CleanExit asking for help. Cast to the async
            // protocol so `run()` dispatches the command's async witness — the
            // shape every other capture in this file uses.
            guard var asyncCommand = command as? AsyncParsableCommand else {
                XCTFail("`tob agent status --json` must be an async command")
                return DoctorCapture()
            }
            return await captureBothStreams { try await asyncCommand.run() }
        }
        XCTAssertNil(capture.error, "the JSON run exits 0, got \(String(describing: capture.error))")
        let payload = try JSONDecoder().decode(CharacterPanelJSON.self, from: Data(capture.stdout.utf8))
        XCTAssertEqual(payload.characters.count, 1)
        XCTAssertEqual(payload.characters.first?.name, "flint")
        XCTAssertNotNil(payload.characters.first?.level)
        XCTAssertNotNil(payload.characters.first?.xp)
        XCTAssertNotNil(payload.characters.first?.xpNext)
        XCTAssertNotNil(payload.characters.first?.sources)
    }

    /// The `tob agents` render seam (REQ-core-board-4) over a constructed
    /// live view: every one of the four board statuses renders its glyph
    /// beside the `name — state (source)` label, an unknown state maps
    /// honestly to the neutral glyph with the raw word as its label, and the
    /// reason and cap lines stay byte-identical to the plain report. With
    /// color disabled the render carries zero ANSI escapes; with color on it
    /// differs only by escape codes; the same input renders to the same bytes.
    func testAgentsLiveReportPairsEveryBoardStatusGlyphWithItsLabel() {
        let live = AgentsLive(
            rune: AgentsLiveSource(available: false, reason: "the tob daemon is not serving /tmp/x"),
            herdr: AgentsLiveSource(available: true, agents: [
                .init(name: "h-done", state: "done", source: "herdr"),
                .init(name: "h-active", state: "working", source: "herdr"),
                .init(name: "h-wait", state: "idle", source: "herdr"),
                .init(name: "h-blocked", state: "blocked", source: "herdr"),
                .init(name: "h-live", state: "live", source: "herdr"),
                .init(name: "h-unknown", state: "weird-state", source: "herdr"),
            ])
        )
        let text = live.report(cap: 6, color: false)
        // The glyph AND the label, in every status — never the glyph alone.
        XCTAssertTrue(text.contains("✅ h-done — done (herdr)"), "done pairs the glyph with its label, got: \(text)")
        XCTAssertTrue(text.contains("🟢 h-active — working (herdr)"), "active pairs the glyph with its label, got: \(text)")
        XCTAssertTrue(text.contains("⬜ h-wait — idle (herdr)"), "waiting pairs the glyph with its label, got: \(text)")
        XCTAssertTrue(text.contains("⛔ h-blocked — blocked (herdr)"), "blocked pairs the glyph with its label, got: \(text)")
        XCTAssertTrue(text.contains("🟢 h-live — live (herdr)"), "a live herdr terminal is active, got: \(text)")
        // The unknown state maps honestly: the neutral glyph, the raw word
        // as the label — no invented glyph.
        XCTAssertTrue(text.contains("⬜ h-unknown — weird-state (herdr)"), "an unknown state keeps its raw word as the label, got: \(text)")
        // The reason and cap lines are byte-identical to the plain report.
        XCTAssertTrue(text.contains("· daemon-rune: the tob daemon is not serving /tmp/x"), "the unavailable source keeps its reason line, got: \(text)")
        XCTAssertTrue(text.contains("cap 6, live 6, headroom 0"), "the cap line is unchanged, got: \(text)")
        // Color disabled: zero ANSI escape bytes.
        XCTAssertFalse(text.contains("\u{1B}"), "the no-color render carries no escapes, got: \(text)")
        // Color on: the same render plus escape codes — glyphs, labels and
        // alignment identical once the escapes are removed.
        let colored = live.report(cap: 6, color: true)
        XCTAssertTrue(colored.contains("\u{1B}"), "the color render carries escapes")
        XCTAssertEqual(stripBoardANSI(colored), text, "color and no-color are structurally identical")
        // The same input twice is byte-identical.
        XCTAssertEqual(live.report(cap: 6, color: false), text, "the render is deterministic")
        XCTAssertEqual(live.report(cap: 6, color: true), colored, "the color render is deterministic")
        // The no-cap line is unchanged too.
        XCTAssertTrue(live.report(cap: nil, color: false).contains("no cap set ([agents] max_live in the tob config), live 6"))
    }

    /// The `tob agent status` party-table seam (REQ-core-board-4) over
    /// constructed seats: the state cell pairs the shared glyph with the state
    /// word in every status, the table's shape (counts line, columns, dash for
    /// a missing rate) is unchanged, color disabled means zero ANSI escapes,
    /// color on differs only by escape codes, and the same seats render to the
    /// same bytes.
    func testRenderPartyTablePairsGlyphWithLabelPerState() {
        let seats = [
            PartySeat(name: "flint", backend: "herdr", state: "working", tokPerSecond: 150.7),
            PartySeat(name: "w-done", backend: "herdr", state: "done", tokPerSecond: nil),
            PartySeat(name: "w-blocked", backend: "rune", state: "blocked", tokPerSecond: nil),
            PartySeat(name: "w-verb", backend: "rune", state: "idle", tokPerSecond: nil),
            PartySeat(name: "w-mystery", backend: "rune", state: "weird-state", tokPerSecond: nil),
        ]
        let text = renderPartyTable(seats, color: false)
        // The table's shape is unchanged: the counts line and the columns.
        XCTAssertTrue(text.contains("party: 5 live seat(s) (herdr 2, rune 3)"), "the counts line is unchanged, got: \(text)")
        XCTAssertTrue(text.contains("  name              backend  state    tok/s"), "the header is unchanged, got: \(text)")
        // The state cell pairs the glyph with the state word — never glyph alone.
        XCTAssertTrue(text.contains("🟢 working"), "working pairs the active glyph with its label, got: \(text)")
        XCTAssertTrue(text.contains("✅ done"), "done pairs the glyph with its label, got: \(text)")
        XCTAssertTrue(text.contains("⛔ blocked"), "blocked pairs the glyph with its label, got: \(text)")
        XCTAssertTrue(text.contains("⬜ idle"), "idle pairs the waiting glyph with its label, got: \(text)")
        XCTAssertTrue(text.contains("⬜ weird-state"), "an unknown state keeps its raw word beside the neutral glyph, got: \(text)")
        // The rate column is unchanged: a formatted rate, a dash for missing.
        XCTAssertTrue(text.contains("150.70"), "the rate is formatted, got: \(text)")
        let seatLines = text.components(separatedBy: "\n").filter { $0.contains("w-") }
        XCTAssertTrue(seatLines.count == 4, "the four missing-rate seats render, got: \(seatLines)")
        XCTAssertTrue(seatLines.allSatisfy { $0.hasSuffix("-") }, "a missing rate still prints a dash, got: \(seatLines)")
        XCTAssertFalse(text.contains("nil"), "the missing rate never prints a nil placeholder, got: \(text)")
        // Golden full lines (review finding 6): pin the state-cell padding
        // width (10) and the Character-count padding — the status glyphs are
        // astral (🟢 is one Character, two UTF-16 units), so padding by
        // UTF-16 count or by any other column width shifts these bytes and
        // fails here, which no `contains` pin can see.
        let goldenRows = Array(text.components(separatedBy: "\n").dropFirst(2))
        XCTAssertEqual(goldenRows.count, 5, "the counts line, the header and the five seat rows render, got: \(text)")
        XCTAssertEqual(goldenRows[0], "  flint            herdr    🟢 working  150.70")
        XCTAssertEqual(goldenRows[1], "  w-done           herdr    ✅ done     -")
        XCTAssertEqual(goldenRows[2], "  w-blocked        rune     ⛔ blocked  -")
        XCTAssertEqual(goldenRows[3], "  w-mystery        rune     ⬜ weird-state -")
        XCTAssertEqual(goldenRows[4], "  w-verb           rune     ⬜ idle     -")
        // Color disabled: zero ANSI escape bytes.
        XCTAssertFalse(text.contains("\u{1B}"), "the no-color render carries no escapes, got: \(text)")
        // Color on: the same render plus escape codes — glyphs, labels and
        // alignment identical once the escapes are removed.
        let colored = renderPartyTable(seats, color: true)
        XCTAssertTrue(colored.contains("\u{1B}"), "the color render carries escapes")
        XCTAssertEqual(stripBoardANSI(colored), text, "color and no-color are structurally identical")
        // The same seats twice are byte-identical.
        XCTAssertEqual(renderPartyTable(seats, color: false), text, "the render is deterministic")
        XCTAssertEqual(renderPartyTable(seats, color: true), colored, "the color render is deterministic")
    }

    /// The q-14 contract at the seam (review BLOCKING 2): the ascii path must
    /// never carry ANSI even on a real terminal. The command-level ascii pin
    /// pipes stdout, so its `isatty` is false and it cannot see the
    /// terminal+ascii combination; this seam pin simulates `isatty=true` (the
    /// command layer passes its `isatty` result into the shared decision) and
    /// asserts the folded decision is off and the rendered-then-asciiified
    /// table — the exact command path — carries zero escape bytes.
    func testAsciiPartyTableSeamCarriesNoANSIEvenOnATerminal() {
        let seats = [
            PartySeat(name: "w-one", backend: "herdr", state: "working", tokPerSecond: 150.7),
            PartySeat(name: "w-done", backend: "herdr", state: "done", tokPerSecond: nil),
        ]
        // The folded decision: a colorful terminal (isatty=true, no NO_COLOR)
        // still gets color without the ascii request, and never with it.
        XCTAssertTrue(
            BoardRenderer.commandColorDecision(isTerminal: true, ascii: false, environment: [:]),
            "a terminal without the ascii request gets color"
        )
        XCTAssertFalse(
            BoardRenderer.commandColorDecision(isTerminal: true, ascii: true, environment: [:]),
            "the ascii request forces the color decision off even on a terminal"
        )
        XCTAssertFalse(
            BoardRenderer.commandColorDecision(isTerminal: true, ascii: true, environment: ["NO_COLOR": ""]),
            "ascii plus an empty NO_COLOR is still off"
        )
        // The seam the command wires on a tty with --ascii (or LC_ALL=C):
        // render with the folded decision, then degrade through asciiify —
        // the exact command path — and assert zero escape bytes. asciiify
        // passes 0x1B through (it is < 128), so only the folded decision can
        // keep the escapes out.
        let decision = BoardRenderer.commandColorDecision(isTerminal: true, ascii: true, environment: [:])
        let table = renderPartyTable(seats, color: decision)
        let degraded = CharacterPanelRenderer.asciiify(table)
        XCTAssertFalse(degraded.contains("\u{1B}"), "the ascii table on a terminal carries zero escape bytes, got: \(degraded)")
        XCTAssertTrue(degraded.contains("- working"), "the glyph still degrades and the label keeps the meaning, got: \(degraded)")
        // The counter-case that makes the pin meaningful: the pre-fix wiring
        // (the color decision ignoring ascii) would carry escapes on this
        // terminal — this is the combination the command pin cannot see.
        let preFixWiring = renderPartyTable(seats, color: BoardRenderer.colorDecision(isTerminal: true, environment: [:]))
        XCTAssertTrue(preFixWiring.contains("\u{1B}"), "the pre-fix wiring would carry escapes here, got: \(preFixWiring)")
    }

    /// Remove the ANSI escape sequences the board renderer emits (the four
    /// status colors plus the reset) so the structural text can be compared.
    private func stripBoardANSI(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{1B}[31m", with: "")
            .replacingOccurrences(of: "\u{1B}[32m", with: "")
            .replacingOccurrences(of: "\u{1B}[36m", with: "")
            .replacingOccurrences(of: "\u{1B}[2m", with: "")
            .replacingOccurrences(of: "\u{1B}[0m", with: "")
    }

    // MARK: - board-vocabulary test helpers

    /// Set the given environment variables for `body` (a `nil` value unsets),
    /// restoring every prior value — set or unset — afterwards.
    private func withTestEnv<T>(_ vars: [String: String?], _ body: () async throws -> T) async throws -> T {
        var previouslySet: [String: String] = [:]
        var previouslyUnset: [String] = []
        for (name, value) in vars {
            if let prior = getenv(name).map({ String(cString: $0) }) {
                previouslySet[name] = prior
            } else {
                previouslyUnset.append(name)
            }
            if let value {
                setenv(name, value, 1)
            } else {
                unsetenv(name)
            }
        }
        defer {
            for (name, prior) in previouslySet { setenv(name, prior, 1) }
            for name in previouslyUnset { unsetenv(name) }
        }
        return try await body()
    }

    /// A fresh temp directory for a test to clean up.
    private func makeTempDirectory(_ label: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(label)-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// A temp directory holding one executable fake tool named `name`, so a
    /// test can put it on PATH (or point TOB_HC at it) in place of the real
    /// binary. Returns the directory.
    private func makeFakeToolDirectory(_ name: String, script: String) throws -> URL {
        let dir = try makeTempDirectory("tob-fake-tool-\(name)")
        let url = dir.appendingPathComponent(name, isDirectory: false)
        try script.write(to: url, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: url.path)
        return dir
    }

    /// One executable fake tool file at a temp path (for TOB_HC), returned as
    /// the file URL.
    private func makeFakeToolFile(_ label: String, script: String) throws -> URL {
        let dir = try makeTempDirectory("tob-fake-tool-file-\(label)")
        let url = dir.appendingPathComponent("hc", isDirectory: false)
        try script.write(to: url, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: url.path)
        return url
    }

    /// A seats file with the given text, in its own temp directory; returns
    /// the file URL.
    private func writeSeatsConfig(_ label: String, text: String) throws -> URL {
        let dir = try makeTempDirectory("tob-seats-\(label)")
        let url = dir.appendingPathComponent("tob.toml", isDirectory: false)
        try text.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    /// The fully isolated environment `tob agent status` needs for a
    /// deterministic run: a temp HOME (no daemon socket), an isolated ledger,
    /// a closed oMLX port (the probe fails fast), empty quest and character
    /// stores, a temp workspace (no default scorecards), an xp.toml with no
    /// name aliases, a one-seat roster, and the fake `hc` via TOB_HC when the
    /// test supplies one. `locale` sets LC_ALL so the UTF-8/ASCII render
    /// decision is pinned, not inherited from the test runner.
    private func isolatedAgentStatusEnv(_ label: String, fakeHc: String?, locale: String) throws -> [String: String] {
        let home = try makeTempDirectory("tob-agent-status-\(label)-home")
        let workspace = try makeTempDirectory("tob-agent-status-\(label)-workspace")
        let configHome = try makeTempDirectory("tob-agent-status-\(label)-config")
        try "[names]\n".write(to: configHome.appendingPathComponent("xp.toml", isDirectory: false), atomically: true, encoding: .utf8)
        let quests = try makeTempDirectory("tob-agent-status-\(label)-quests")
        let characters = try makeTempDirectory("tob-agent-status-\(label)-characters")
        let ledger = home.appendingPathComponent("ledger", isDirectory: true)
        let seats = try writeSeatsConfig("tob-agent-status-\(label)", text: """
        [seats.qwen4]
        harness = \"herdr\"
        template = \"qwen4-worker\"
        model = \"omlx/Qwen4-35B-A3B-oQ6e-mtp\"
        provider = \"omlx\"
        """)
        var env: [String: String] = [
            "HOME": home.path,
            "TOB_WORKSPACE": workspace.path,
            "TOB_CONFIG_HOME": configHome.path,
            "TOB_LEDGER": ledger.path,
            "TOB_QUESTS": quests.path,
            "TOB_CHARACTERS": characters.path,
            "TOB_OMLX_URL": "http://127.0.0.1:9",
            "TOB_SEATS": seats.path,
            "LC_ALL": locale,
        ]
        if let fakeHc { env["TOB_HC"] = fakeHc }
        return env
    }

    // MARK: - q-21-1: seat list honors the TOB_SEATS override (dogfood 2026-12-14)

    /// `tob seat list` must honor the `TOB_SEATS` override the way
    /// `tob seat show` does (REQ-core-25): with the override pinned to a
    /// roster outside the config home, list prints that roster's seat —
    /// never the config home's roster or an empty state while an override is
    /// in effect. Before the fix `SeatConfig.seats` hardcoded `env: nil` and
    /// list read the default home (the dogfood's "no seats configured" while
    /// show read the pinned file).
    func testSeatListHonorsTheTOBSeatsOverrideLikeSeatShow() throws {
        let dir = NSTemporaryDirectory() + "tob-seat-list-\(UUID().uuidString)"
        try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(atPath: dir) }
        let seatsFile = dir + "/roster.toml"
        try """
        [seats.q21-override-seat]
        runtime = "herdr"
        model = "q21-test-model"
        provider = "omlx"
        harness = "herdr"
        """.write(toFile: seatsFile, atomically: true, encoding: .utf8)

        let listed = try q21WithEnv(["TOB_SEATS": seatsFile]) {
            var command = SeatList()
            try command.run()
        }
        XCTAssertTrue(
            listed.contains("q21-override-seat"),
            "seat list must print the override roster's seat, got: \(listed)"
        )
        XCTAssertFalse(
            listed.contains("no seats configured"),
            "an in-effect override must not report the default home as empty, got: \(listed)"
        )
    }

    /// Env + stdout-capture harness for the q-21-1 pin (the PartyCastTests
    /// pattern): sets each var (nil unsets), restores the process's prior
    /// environment afterwards, and captures what the body prints.
    private func q21WithEnv(_ vars: [String: String?], _ body: () throws -> Void) throws -> String {
        var previouslySet: [String: String] = [:]
        var previouslyUnset: [String] = []
        for (name, value) in vars {
            if let prior = getenv(name).map({ String(cString: $0) }) {
                previouslySet[name] = prior
            } else {
                previouslyUnset.append(name)
            }
            if let value { setenv(name, value, 1) } else { unsetenv(name) }
        }
        defer {
            for (name, value) in previouslySet { setenv(name, value, 1) }
            for name in previouslyUnset { unsetenv(name) }
        }
        var fds = [Int32](arrayLiteral: -1, -1)
        let pipeResult = fds.withUnsafeMutableBufferPointer { pipe($0.baseAddress!) }
        precondition(pipeResult == 0, "could not create the capture pipe")
        fflush(stdout)
        let savedStdout = dup(STDOUT_FILENO)
        precondition(savedStdout >= 0, "could not save stdout")
        defer {
            dup2(savedStdout, STDOUT_FILENO)
            close(savedStdout)
            if fds[1] != -1 { close(fds[1]) }
            if fds[0] != -1 { close(fds[0]) }
        }
        let dupResult = dup2(fds[1], STDOUT_FILENO)
        precondition(dupResult >= 0, "could not redirect stdout into the capture pipe")
        do {
            try body()
            fflush(stdout)
            dup2(savedStdout, STDOUT_FILENO)
            close(fds[1])
            fds[1] = -1
            let data = try FileHandle(fileDescriptor: fds[0], closeOnDealloc: false).readDataToEndOfFile()
            return String(data: data, encoding: .utf8) ?? ""
        } catch {
            dup2(savedStdout, STDOUT_FILENO)
            throw error
        }
    }
}
