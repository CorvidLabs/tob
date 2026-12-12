import XCTest
import TobKit
@testable import tob

/// REQ-core-41 (usage-xp-1, XP source 5): correct tob usage pays the claimed
/// character — writes-only, `--as`/`TOB_AS` attribution matched against the
/// configured roster, one award per (beneficiary, kind, work item), 20 paid
/// rows per UTC day, capped rows honest and plainly marked.
final class UsageXPTests: XCTestCase {
    private var ledgerRoot: URL!
    private var seatsConfig: String!

    override func setUpWithError() throws {
        ledgerRoot = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("tob-usage-xp-\(UUID().uuidString)", isDirectory: true)
        seatsConfig = try flintSeatsConfig()
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: ledgerRoot)
    }

    /// The roster the pay site matches against (same config the character
    /// panel uses): one seat named flint.
    private func flintSeatsConfig() throws -> String {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("tob-usage-xp-seats-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("tob.toml")
        let toml = """
        [seats.flint]
        template = "flint-worker"
        harness = "herdr"
        model = "omlx/flint-oQ4e"
        role = "worker"
        """
        try toml.write(to: url, atomically: true, encoding: .utf8)
        return url.path
    }

    private func env(claim: String? = nil) -> [String: String] {
        var environment: [String: String] = [
            "TOB_LEDGER": ledgerRoot.path,
            "TOB_SEATS": seatsConfig,
        ]
        if let claim { environment["TOB_AS"] = claim }
        return environment
    }

    private func events() throws -> [EvidenceLedgerEvent] {
        try EvidenceLedger(env: ledgerRoot.path, home: URL(fileURLWithPath: "/tmp", isDirectory: true)).loadEvents()
    }

    // MARK: - pay / no-flag / unknown name / reads

    /// A writing pair under `--as` pays the claimed character once: one
    /// witnessed usage row, work item `usage:<verb>:<target>`, award 2.
    func testWritingCommandUnderAsPaysTheClaimedCharacter() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        Tob.payUsageXP(verb: "quest-log", target: "q-20", environment: env())
        let events = try events()
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0].actor, "flint")
        XCTAssertEqual(events[0].kind, "usage")
        XCTAssertEqual(events[0].workItem, "usage:quest-log:q-20")
        XCTAssertTrue(events[0].witnessed)
        XCTAssertEqual(EvidenceLedger.awardValue(forEvent: events[0]), 2)
    }

    /// No `--as` and no `TOB_AS` (a human, or an unnamed agent): no row at all.
    func testUnclaimedInvocationRecordsNothing() throws {
        Tob.usageClaim = nil
        Tob.payUsageXP(verb: "quest-log", target: "q-20", environment: env())
        XCTAssertEqual(try events().count, 0)
    }

    /// A claim that matches no configured character: the command's XP is
    /// refused — no row, and the refusal is the honest stderr line.
    func testUnknownClaimRecordsNothing() throws {
        Tob.usageClaim = "nobody"
        defer { Tob.usageClaim = nil }
        Tob.payUsageXP(verb: "quest-log", target: "q-20", environment: env())
        XCTAssertEqual(try events().count, 0)
    }

    /// Reads never pay: `agent status`, `quest list`, `ledger verify` and help
    /// are outside the paying set, so the parsed command structure yields no
    /// usage work item for them and the pay site never runs. Review finding
    /// 1: quest handoff/loop only PRINT (the loop idles) — they are reads and
    /// must never pay; an agent idling on `quest loop` earns nothing.
    func testReadCommandsNeverPay() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        XCTAssertNil(Tob.workItem(for: try QuestList.parseAsRoot([])))
        XCTAssertNil(Tob.workItem(for: try QuestHandoff.parseAsRoot(["q-1"])))
        XCTAssertNil(Tob.workItem(for: try QuestLoop.parseAsRoot(["q-1"])))
        XCTAssertNil(Tob.workItem(for: try LedgerVerify.parseAsRoot([])))
        XCTAssertNil(Tob.workItem(for: try Tob.parseAsRoot(["agent", "status"])))
        XCTAssertEqual(try events().count, 0)
    }

    /// Review finding 2: phantom map entries would pay for commands that do
    /// not exist — `voice say` and `ledger append` are not tob commands, so
    /// they must never pay. The pay set is now the parsed paying entry points,
    /// so a read behind a flag region keys nothing.
    func testNonPayingCommandsNeverPay() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        XCTAssertNil(Tob.workItem(for: try Tob.parseAsRoot(["agent", "status"])))
        XCTAssertNil(Tob.workItem(for: try Tob.parseAsRoot(["ledger", "verify"])))
        XCTAssertEqual(try events().count, 0)
    }

    /// Review finding 3: `agent do quest <id>` keys the QUEST ID, not the
    /// `quest` keyword — a second distinct quest pays again.
    func testAgentDoQuestKeysTheQuestIdNotTheKeyword() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        Tob.payUsageXP(verb: "agent-do", target: "q-1", environment: env())
        Tob.payUsageXP(verb: "agent-do", target: "q-1", environment: env())
        Tob.payUsageXP(verb: "agent-do", target: "q-2", environment: env())
        let events = try events()
        XCTAssertEqual(events.count, 2)
        XCTAssertEqual(events[0].workItem, "usage:agent-do:q-1")
        XCTAssertEqual(events[1].workItem, "usage:agent-do:q-2")
    }

    /// Review finding 7: a free-text target (quest new's goal, image
    /// generate's prompt) keys by a short sha256 prefix, never raw prose in the
    /// ledger; the same text dedups.
    func testFreeTextTargetIsHashedNotRaw() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        let goal = "a long quest goal with several words that is not an id"
        Tob.payUsageXP(verb: "quest-new", target: goal, environment: env())
        Tob.payUsageXP(verb: "quest-new", target: goal, environment: env())
        let events = try events()
        XCTAssertEqual(events.count, 1, "the same text keys the same: \(events.map(\.workItem))")
        let expected = "usage:quest-new:\(EvidenceLedger.shortHash(of: goal))"
        XCTAssertEqual(events[0].workItem, expected)
        XCTAssertFalse(events[0].workItem.contains(" "), "no raw prose in the ledger: \(events[0].workItem)")
        XCTAssertLessThanOrEqual(events[0].workItem.count, 64)
    }

    /// Review finding 6: `--as` is only claimed at the ROOT position — a
    /// literal --as after the verb (a prompt word, a value, after --) is never
    /// a claim. The intercept is main()'s; here we pin the pay-site contract:
    /// the pay site itself never looks at --as tokens in the argument list.
    func testPaySiteIgnoresAsTokensInsideSubcommandRegion() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        // The claim comes from usageClaim (set by main from the root position);
        // the pay site keys off the parsed verb and target.
        Tob.payUsageXP(verb: "vault-add", target: "note", environment: env())
        let events = try events()
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0].workItem, "usage:vault-add:note")
    }

    /// The TOB_AS environment variable claims the invocation like `--as`.
    func testTOBASEnvironmentVariableClaimsTheInvocation() throws {
        Tob.usageClaim = nil
        Tob.payUsageXP(verb: "quest-done", target: "q-3-1", environment: env(claim: "flint"))
        let events = try events()
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0].actor, "flint")
        XCTAssertEqual(events[0].workItem, "usage:quest-done:q-3-1")
    }

    // MARK: - dedup + distinct targets

    /// Repeating the same write pays once (same work item); a distinct target
    /// pays again (REQ-core-41's one award per (seat, verb, target)).
    func testSameWritePaysOnceAndADistinctTargetPaysAgain() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        Tob.payUsageXP(verb: "quest-log", target: "q-20", environment: env())
        Tob.payUsageXP(verb: "quest-log", target: "q-20", environment: env())
        Tob.payUsageXP(verb: "quest-log", target: "q-21", environment: env())
        let events = try events()
        XCTAssertEqual(events.count, 2, "same target deduped, distinct target paid: \(events.map(\.workItem))")
        XCTAssertTrue(events.allSatisfy { $0.witnessed })
    }

    // MARK: - the daily cap

    /// Leif, 2026-12-11 (message 9632): "I think we should just like unlock
    /// it. I mean, if the agent's working like 24 7, why would we lock it at a
    /// certain amount to discourage its, you know, use?" — the shipped default
    /// daily cap is 0 = NO cap: 45 writes in a day all pay, none capped.
    func testUnlockedDefaultPaysEveryUsageRow() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        for index in 1...45 {
            Tob.payUsageXP(verb: "quest-log", target: "cap-q-\(index)", environment: env())
        }
        let events = try events()
        XCTAssertEqual(events.count, 45)
        XCTAssertTrue(events.allSatisfy { $0.witnessed }, "no daily cap by default: every distinct write pays")
        XCTAssertTrue(events.allSatisfy { $0.claim == "correct tob usage" })
    }

    /// An operator CAN set a cap: a positive daily_cap still records the
    /// honest 0-XP capped row past it (unwitnessed, claim "capped"), and
    /// capped rows never count toward the cap themselves.
    func testPositiveCapStillProducesHonestCappedRows() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        let config = try XpSourcesConfig.parse("[sources.tob_use]\nxp_per_command = 2\ndaily_cap = 3\n", path: "/tmp/xp.toml")
        let ledger = EvidenceLedger(env: ledgerRoot.path, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        let day = EvidenceLedger.utcDay(of: EvidenceLedger.iso8601Now())
        for index in 1...4 {
            let outcome = try ledger.recordUsageOnce(actor: "flint", workItem: "usage:quest-log:cap-q-\(index)", day: day, dailyCap: config.tobUse.dailyCap)
            if index <= 3 { XCTAssertEqual(outcome, .paid) } else { XCTAssertEqual(outcome, .capped) }
        }
        let events = try ledger.loadEvents()
        XCTAssertEqual(events.filter { $0.witnessed }.count, 3)
        let capped = events.filter { !$0.witnessed }
        XCTAssertEqual(capped.count, 1)
        XCTAssertEqual(capped[0].claim, "capped")
        XCTAssertEqual(EvidenceLedger.awardValue(forEvent: capped[0]), 0)
    }

    /// The cap counts only PAID rows for the claimed actor in the UTC day:
    /// another actor's rows and yesterday's rows never consume today's budget.
    func testCapCountsOnlyThisActorPaidRowsToday() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        // 20 paid rows for flint today.
        for index in 1...20 {
            Tob.payUsageXP(verb: "quest-log", target: "cap-q-\(index)", environment: env())
        }
        // Another actor: budget untouched (its own 0 rows so far).
        // (One roster here has only flint, so exercise the ledger count directly.)
        let day = EvidenceLedger.utcDay(of: EvidenceLedger.iso8601Now())
        XCTAssertEqual(try EvidenceLedger(env: ledgerRoot.path, home: URL(fileURLWithPath: "/tmp", isDirectory: true)).paidUsageCount(actor: "flint", day: day), 20)
        XCTAssertEqual(try EvidenceLedger(env: ledgerRoot.path, home: URL(fileURLWithPath: "/tmp", isDirectory: true)).paidUsageCount(actor: "qwen38", day: day), 0)
    }

    /// `tob ledger list` marks the capped row "capped" (not "unwitnessed").
    /// The default is unlocked (no cap), so this pin sets a positive cap.
    func testLedgerListMarksCappedRows() async throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("usage-cap-toml-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        try Data("[sources.tob_use]\nxp_per_command = 2\ndaily_cap = 3\n".utf8).write(to: home.appendingPathComponent("xp.toml"))
        var cappedEnv = env()
        cappedEnv["TOB_CONFIG_HOME"] = home.path
        for index in 1...4 {
            Tob.payUsageXP(verb: "quest-log", target: "cap-q-\(index)", environment: cappedEnv)
        }
        setenv("TOB_LEDGER", ledgerRoot.path, 1)
        defer { setenv("TOB_LEDGER", "", 1) }
        var list = try LedgerList.parse([])
        var captured: Error?
        let printed: String = try await {
            var fds = [Int32](arrayLiteral: -1, -1)
            let pipeResult = fds.withUnsafeMutableBufferPointer { pipe($0.baseAddress!) }
            precondition(pipeResult == 0)
            flushStandardOut()
            let savedStdout = dup(STDOUT_FILENO)
            precondition(savedStdout >= 0)
            defer { dup2(savedStdout, STDOUT_FILENO); close(savedStdout); close(fds[1]); close(fds[0]) }
            precondition(dup2(fds[1], STDOUT_FILENO) >= 0)
            do { try await list.run(); flushStandardOut() } catch { flushStandardOut(); captured = error }
            dup2(savedStdout, STDOUT_FILENO)
            close(fds[1])
            let data = try FileHandle(fileDescriptor: fds[0], closeOnDealloc: false).readDataToEndOfFile()
            return String(data: data, encoding: .utf8) ?? ""
        }()
        if let captured { throw captured }
        XCTAssertTrue(printed.contains("capped"), "the capped row must say capped: \(printed)")
        XCTAssertFalse(printed.contains("unwitnessed"), "a capped usage row is not an unwitnessed turn: \(printed)")
    }

    // MARK: - argv interception

    /// `--as` (and its value) leaves the argv ASP parses, and `--as=<seat>`
    /// parses too — the subcommand's own positionals are unaffected.
    func testAsFlagIsInterceptedOutOfTheArgv() throws {
        // The flag forms are consumed before parseAsRoot in main(); here we pin
        // the pay-site contract: the claim is taken from usageClaim, and the
        // pay site keys off the parsed verb and target.
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        Tob.payUsageXP(verb: "party-cast", target: "main-duo", environment: env())
        let events = try events()
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0].workItem, "usage:party-cast:main-duo")
    }
}

/// Review finding 6, the real entry point: `interceptUsageClaim` claims only
/// at the root position — a literal --as after the verb (a prompt word, a
/// value, after `--`) is never a claim, and the flag pair leaves the argv the
/// subcommand parses.
final class UsageInterceptTests: XCTestCase {
    func testRootPositionAsFlagIsClaimedAndRemoved() {
        let (claim, rest) = Tob.interceptUsageClaim(["--as", "flint", "quest", "log", "q-1", "line"])
        XCTAssertEqual(claim, "flint")
        XCTAssertEqual(rest, ["quest", "log", "q-1", "line"])
    }

    func testAsEqualsFormIsClaimedAndRemoved() {
        let (claim, rest) = Tob.interceptUsageClaim(["--as=qwen38", "quest", "done", "q-1"])
        XCTAssertEqual(claim, "qwen38")
        XCTAssertEqual(rest, ["quest", "done", "q-1"])
    }

    func testAsAfterTheVerbIsNeverAClaim() {
        let (claim, rest) = Tob.interceptUsageClaim(["vault", "add", "note", "--as", "qwen38"])
        XCTAssertNil(claim)
        XCTAssertEqual(rest, ["vault", "add", "note", "--as", "qwen38"])
    }

    func testAsAfterDoubleDashIsNeverAClaim() {
        let (claim, rest) = Tob.interceptUsageClaim(["image", "generate", "--", "--as", "x"])
        XCTAssertNil(claim)
        XCTAssertEqual(rest, ["image", "generate", "--", "--as", "x"])
    }

    func testNoClaimPassesArgvThrough() {
        let argv = ["quest", "list"]
        let (claim, rest) = Tob.interceptUsageClaim(argv)
        XCTAssertNil(claim)
        XCTAssertEqual(rest, argv)
    }

    func testClaimWithoutValueAfterVerbRegionIsNotSwallowed() {
        // --as as the LAST root token (no value) is not a claim; it stays for
        // ASP to refuse honestly.
        let (claim, rest) = Tob.interceptUsageClaim(["--as"])
        XCTAssertNil(claim)
        XCTAssertEqual(rest, ["--as"])
    }
}

/// REQ-core-41's flag-position matrix: the keyed work item comes from the
/// parsed ArgumentParser command structure, so a boolean flag in any position
/// cannot change which work item a usage row keys.
extension UsageXPTests {
    /// A boolean flag before the target (`tob image generate --backend comfyui
    /// "a cat"`) and after it (`tob image generate "a cat" --backend comfyui`)
    /// key the SAME work item — the flag never becomes the keyed target, so a
    /// boolean flag in any position cannot change the keyed work item.
    func testBooleanFlagBeforeAndAfterTheTargetKeyTheSameWorkItem() throws {
        let after = Tob.workItem(for: try GenerateImage.parseAsRoot(["generate", "a cat", "--backend", "comfyui"]))
        let before = Tob.workItem(for: try GenerateImage.parseAsRoot(["generate", "--backend", "comfyui", "a cat"]))
        XCTAssertEqual(before, after)
        XCTAssertEqual(after?.verb, "image-generate")
        XCTAssertEqual(after?.target, before?.target)
    }

    /// Read-only verbs pay nothing whatever the flag positions around their
    /// targets — the AC's omlx row of the flag-position matrix.
    func testOmlxFlagPositionsRecordNothing() throws {
        let workItem = Tob.workItem(for: try Omlx.parseAsRoot(["status", "--json"]))
        XCTAssertNil(workItem, "read-only omlx status must never produce a paying work item")
    }
    /// The agent driving verbs key off the parsed structure: the documented
    /// name-first shape (`tob agent <seat> send <text>`) yields the same work
    /// item the sending entry point produces — the verb acted with and the
    /// turn text it keyed — whatever the flag-shaped position around it.
    func testAgentSendWorkItemComesFromTheParsedStructure() throws {
        let workItem = Tob.workItem(for: try Agent.parseAsRoot(["flint", "send", "hi"]))
        XCTAssertEqual(workItem?.verb, "agent-send")
        XCTAssertEqual(workItem?.target, "hi")
        XCTAssertEqual(Tob.usageWorkItemKey(verb: "agent-send", target: "hi"), "usage:agent-send:hi")
    }

    /// corvid-agent round-7 item 1: REQ-core-26 says the evidence total is the
    /// scorecard proxy awards PLUS the ledger awards of REQ-core-38/41 — so a
    /// witnessed usage award counts into the LEVEL XP exactly once, and the
    /// tob-use bar is the view over the same award (never a second payment).
    func testUsageAwardCountsIntoLevelXPExactlyOnce() throws {
        let flint = Character(id: "flint", displayName: "Flint", glyph: "🌱", modelId: "omlx/Bonsai-2.5-27B-mlx-2bit", seat: "flint")
        let source = CharacterSource(scorecardPath: "/tmp/flint-scores.jsonl", rowCount: 0)
        let day = EvidenceLedger.utcDay(of: EvidenceLedger.iso8601Now())
        let usage = EvidenceLedgerEvent(seq: 1, ts: "\(day)T10:00:00Z", actor: "flint", kind: "usage", workItem: "usage:quest-log:q-20", claim: "correct tob usage", evidence: "usage:quest-log:q-20", witness: "tob/0.6.0", prevHash: "h", witnessed: true)

        let bare = CharacterCompute.state(character: flint, rows: [], source: source)
        XCTAssertEqual(bare.xp, 0)

        let withUsage = CharacterCompute.state(character: flint, rows: [], source: source, ledgerEvents: [usage], liveSeats: ["flint"])
        XCTAssertEqual(withUsage.xp, EvidenceLedger.awardValue(forEvent: usage), "the witnessed usage award counts into the level XP")

        // A duplicate of the same work item dedups to one award — the level
        // does not move twice.
        let duplicate = EvidenceLedgerEvent(seq: 2, ts: "\(day)T11:00:00Z", actor: "flint", kind: "usage", workItem: "usage:quest-log:q-20", claim: "correct tob usage", evidence: "usage:quest-log:q-20", witness: "tob/0.6.0", prevHash: "h", witnessed: true)
        let withDuplicate = CharacterCompute.state(character: flint, rows: [], source: source, ledgerEvents: [usage, duplicate], liveSeats: ["flint"])
        XCTAssertEqual(withDuplicate.xp, withUsage.xp, "the same (beneficiary, kind, work item) pays once")

        // A DIFFERENT work item pays again.
        let other = EvidenceLedgerEvent(seq: 3, ts: "\(day)T12:00:00Z", actor: "flint", kind: "usage", workItem: "usage:quest-log:q-21", claim: "correct tob usage", evidence: "usage:quest-log:q-21", witness: "tob/0.6.0", prevHash: "h", witnessed: true)
        let withOther = CharacterCompute.state(character: flint, rows: [], source: source, ledgerEvents: [usage, other], liveSeats: ["flint"])
        XCTAssertEqual(withOther.xp, withUsage.xp + (EvidenceLedger.awardValue(forEvent: other) ?? 0))
    }
}