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
        Tob.payUsageXP(arguments: ["quest", "log", "q-20", "a line"], environment: env())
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
        Tob.payUsageXP(arguments: ["quest", "log", "q-20", "a line"], environment: env())
        XCTAssertEqual(try events().count, 0)
    }

    /// A claim that matches no configured character: the command's XP is
    /// refused — no row, and the refusal is the honest stderr line.
    func testUnknownClaimRecordsNothing() throws {
        Tob.usageClaim = "nobody"
        defer { Tob.usageClaim = nil }
        Tob.payUsageXP(arguments: ["quest", "log", "q-20", "a line"], environment: env())
        XCTAssertEqual(try events().count, 0)
    }

    /// Reads never pay: `agent status`, `quest list`, `ledger verify` and help
    /// are outside the paying verb map even under a valid claim. Review finding
    /// 1: quest handoff/loop only PRINT (the loop idles) — they are reads and
    /// must never pay; an agent idling on `quest loop` earns nothing.
    func testReadCommandsNeverPay() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        Tob.payUsageXP(arguments: ["agent", "status"], environment: env())
        Tob.payUsageXP(arguments: ["quest", "list"], environment: env())
        Tob.payUsageXP(arguments: ["ledger", "verify"], environment: env())
        Tob.payUsageXP(arguments: ["help"], environment: env())
        Tob.payUsageXP(arguments: ["quest", "handoff", "q-1", "note"], environment: env())
        Tob.payUsageXP(arguments: ["quest", "loop", "q-1"], environment: env())
        XCTAssertEqual(try events().count, 0)
    }

    /// Review finding 2: phantom map entries would pay for commands that do
    /// not exist — `voice say` and `ledger append` are not tob commands, so
    /// they must never pay.
    func testPhantomCommandsNeverPay() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        Tob.payUsageXP(arguments: ["voice", "say", "hello"], environment: env())
        Tob.payUsageXP(arguments: ["ledger", "append"], environment: env())
        XCTAssertEqual(try events().count, 0)
    }

    /// Review finding 3: `agent do quest <id>` keys the QUEST ID, not the
    /// `quest` keyword — a second distinct quest pays again. F6: the driving
    /// shape is name-first, so the named seat leads and the quest id keys the
    /// pay.
    func testAgentDoQuestKeysTheQuestIdNotTheKeyword() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        Tob.payUsageXP(arguments: ["agent", "flint", "do", "quest", "q-1"], environment: env())
        Tob.payUsageXP(arguments: ["agent", "flint", "do", "quest", "q-1"], environment: env())
        Tob.payUsageXP(arguments: ["agent", "flint", "do", "quest", "q-2"], environment: env())
        let events = try events()
        XCTAssertEqual(events.count, 2)
        XCTAssertEqual(events[0].workItem, "usage:agent-do:q-1")
        XCTAssertEqual(events[1].workItem, "usage:agent-do:q-2")
    }

    /// Review finding 7: a free-text target (quest new's goal) keys by a short
    /// sha256 prefix, never raw prose in the ledger; the same text dedups.
    func testFreeTextTargetIsHashedNotRaw() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        let goal = "a long quest goal with several words that is not an id"
        Tob.payUsageXP(arguments: ["quest", "new", goal], environment: env())
        Tob.payUsageXP(arguments: ["quest", "new", goal], environment: env())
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
        // a --as token deeper in the argv is just text the subcommand owns.
        Tob.payUsageXP(arguments: ["vault", "add", "note", "--as", "qwen38"], environment: env())
        let events = try events()
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0].actor, "flint", "the claim is the root --as, not a subcommand token")
    }

    /// F6 (v0.4.0 review): the name-first driving shape `tob agent <seat> <verb>`
    /// pays the named seat — the named seat's stop earns its usage row — and the
    /// verb-first driving mis-shape the CLI refuses pays nothing at the pay site.
    func testVerbFirstAgentDrivingMisShapePaysNothing() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        Tob.payUsageXP(arguments: ["agent", "do", "quest", "q-1"], environment: env())
        XCTAssertEqual(try events().count, 0, "the verb-first driving shape is refused; it must not pay")
    }

    /// The TOB_AS environment variable claims the invocation like `--as`.
    func testTOBASEnvironmentVariableClaimsTheInvocation() throws {
        Tob.usageClaim = nil
        Tob.payUsageXP(arguments: ["quest", "done", "q-3-1"], environment: env(claim: "flint"))
        let events = try events()
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0].actor, "flint")
        XCTAssertEqual(events[0].workItem, "usage:quest-done:q-3-1")
    }

    // MARK: - F8: the honest n/a run pays nothing

    /// F8 (v0.4.0 review): the ledger-ci-sync usage pay is gated at the pay
    /// site — an invocation whose ci-sync never synced a green run pays
    /// nothing, and the honest n/a keeps its pinned exit-0 semantics.
    func testLedgerCiSyncWithoutASyncedGreenRunPaysNothing() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        Tob.ciSyncGreenRunSynced = false
        Tob.payUsageXP(arguments: ["ledger", "ci-sync"], environment: env())
        XCTAssertEqual(try events().count, 0, "an honest n/a (nothing synced) must pay nothing")
    }

    // MARK: - dedup + distinct targets

    /// Repeating the same write pays once (same work item); a distinct target
    /// pays again (REQ-core-41's one award per (seat, verb, target)).
    func testSameWritePaysOnceAndADistinctTargetPaysAgain() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        Tob.payUsageXP(arguments: ["quest", "log", "q-20", "a"], environment: env())
        Tob.payUsageXP(arguments: ["quest", "log", "q-20", "b"], environment: env())
        Tob.payUsageXP(arguments: ["quest", "log", "q-21", "c"], environment: env())
        let events = try events()
        XCTAssertEqual(events.count, 2, "same target deduped, distinct target paid: \(events.map(\.workItem))")
        XCTAssertTrue(events.allSatisfy { $0.witnessed })
    }

    // MARK: - F9: one capped row per (seat, work item, UTC day)

    /// F9 (Leif-confirmed): one capped row per (seat, work item, UTC day) — a
    /// repeat of the same write past the cap is a duplicate, not a second capped
    /// row; distinct targets each get their own capped row.
    func testSameTargetTwiceOverTheCapIsOneCappedRow() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        // Spend the day's budget: 20 paid rows, then the 21st distinct write caps.
        for index in 1...20 {
            Tob.payUsageXP(arguments: ["quest", "log", "cap-f9-q-\(index)", "line"], environment: env())
        }
        Tob.payUsageXP(arguments: ["quest", "log", "cap-f9-q-21", "line"], environment: env())
        let afterCap = try events()
        XCTAssertEqual(afterCap.count, 21)
        XCTAssertEqual(afterCap.filter { !$0.witnessed }.count, 1)
        // The capped write, paid again over the same UTC day, is a duplicate — one
        // capped row per (seat, work item, UTC day), not a second capped row.
        Tob.payUsageXP(arguments: ["quest", "log", "cap-f9-q-21", "line"], environment: env())
        let afterRepeat = try events()
        XCTAssertEqual(afterRepeat.count, 21, "the repeat of the capped write is a duplicate, not a second capped row")
    }

    // MARK: - the daily cap

    /// Row 21 in a UTC day records the honest 0-XP capped row: unwitnessed,
    /// claim "capped", work item still the exact write — and capped rows never
    /// count toward the cap themselves.
    func testRowTwentyOneIsTheCappedZeroXPRow() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        for index in 1...21 {
            Tob.payUsageXP(arguments: ["quest", "log", "cap-q-\(index)", "line \(index)"], environment: env())
        }
        let events = try events()
        XCTAssertEqual(events.count, 21)
        let paid = events.filter { $0.witnessed }
        let capped = events.filter { !$0.witnessed }
        XCTAssertEqual(paid.count, 20)
        XCTAssertEqual(capped.count, 1)
        XCTAssertEqual(capped[0].claim, "capped")
        XCTAssertEqual(capped[0].workItem, "usage:quest-log:cap-q-21")
        XCTAssertEqual(EvidenceLedger.awardValue(forEvent: capped[0]), 0)
    }

    /// The cap counts only PAID rows for the claimed actor in the UTC day:
    /// another actor's rows and yesterday's rows never consume today's budget.
    func testCapCountsOnlyThisActorPaidRowsToday() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        // 20 paid rows for flint today.
        for index in 1...20 {
            Tob.payUsageXP(arguments: ["quest", "log", "cap-q-\(index)", "line"], environment: env())
        }
        // Another actor: budget untouched (its own 0 rows so far).
        // (One roster here has only flint, so exercise the ledger count directly.)
        let day = EvidenceLedger.utcDay(of: EvidenceLedger.iso8601Now())
        XCTAssertEqual(try EvidenceLedger(env: ledgerRoot.path, home: URL(fileURLWithPath: "/tmp", isDirectory: true)).paidUsageCount(actor: "flint", day: day), 20)
        XCTAssertEqual(try EvidenceLedger(env: ledgerRoot.path, home: URL(fileURLWithPath: "/tmp", isDirectory: true)).paidUsageCount(actor: "qwen38", day: day), 0)
    }

    // MARK: - capped rows render plainly

    /// `tob ledger list` marks the capped row "capped" (not "unwitnessed").
    func testLedgerListMarksCappedRows() async throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        for index in 1...21 {
            Tob.payUsageXP(arguments: ["quest", "log", "cap-q-\(index)", "line"], environment: env())
        }
        setenv("TOB_LEDGER", ledgerRoot.path, 1)
        defer { setenv("TOB_LEDGER", "", 1) }
        var list = try LedgerList.parse([])
        var captured: Error?
        let printed: String = try await {
            var fds = [Int32](arrayLiteral: -1, -1)
            let pipeResult = fds.withUnsafeMutableBufferPointer { pipe($0.baseAddress!) }
            precondition(pipeResult == 0)
            fflush(stdout)
            let savedStdout = dup(STDOUT_FILENO)
            precondition(savedStdout >= 0)
            defer { dup2(savedStdout, STDOUT_FILENO); close(savedStdout); close(fds[1]); close(fds[0]) }
            precondition(dup2(fds[1], STDOUT_FILENO) >= 0)
            do { try await list.run(); fflush(stdout) } catch { fflush(stdout); captured = error }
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
        // arguments handed to payUsageXP already start at the verb.
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        Tob.payUsageXP(arguments: ["party", "cast", "main-duo", "--shape", "advisors"], environment: env())
        let events = try events()
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0].workItem, "usage:party-cast:main-duo")
    }

    // MARK: - F5: the real target of a writing argv

    /// F5 (v0.4.0 review HIGH): the pay site's work item is the parsed
    /// command's real positional — flag-first and flag-last argv shapes resolve
    /// to the SAME write (and pay once), and a different prompt is a different
    /// write that pays again.
    func testFlagOrderingsResolveToTheSameWorkItemAndDifferentPromptsPayAgain() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        Tob.payUsageXP(arguments: ["image", "generate", "--model", "sd15", "a cat"], environment: env())
        Tob.payUsageXP(arguments: ["image", "generate", "a cat", "--model", "sd15"], environment: env())
        Tob.payUsageXP(arguments: ["image", "generate", "--backend", "comfyui", "a cat"], environment: env())
        Tob.payUsageXP(arguments: ["image", "generate", "a cat"], environment: env())
        let recorded = try events()
        XCTAssertEqual(recorded.count, 1, "flag-first / flag-last / flag-free argv for the same prompt dedup to one pay: \(recorded.map(\.workItem))")
        XCTAssertEqual(recorded[0].workItem, "usage:image-generate:\(EvidenceLedger.shortHash(of: "a cat"))")
        Tob.payUsageXP(arguments: ["image", "generate", "a dog"], environment: env())
        let afterPay = try events()
        XCTAssertEqual(afterPay.count, 2, "a different prompt is a different write and pays again")
    }

    // MARK: - F6: the name-first driving shape pays the named seat

    /// F6 (v0.4.0 review HIGH): the name-first driving shape `tob agent <seat>
    /// stop` pays the named seat — the pay map resolves the seat the way the
    /// name-first CLI shape carries it, so the seat's stop earns its usage row.
    func testNameFirstAgentStopPaysTheNamedSeat() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        Tob.payUsageXP(arguments: ["agent", "qwen38", "stop"], environment: env())
        let events = try events()
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0].actor, "flint")
        XCTAssertEqual(events[0].workItem, "usage:agent-stop:qwen38")
        XCTAssertTrue(events[0].witnessed)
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

/// F12 (v0.4.0 review LOW): the driving mis-shapes the name-first agent shape
/// cannot hold — `tob agent stop <seat>`, `tob agent send <text>`,
/// `tob agent do quest <id>`-shaped argv — refuse with the documented shape's
/// usage line, before the real parser sees them, so the error is the documented
/// shape rather than ArgumentParser's generic "Unexpected argument".
final class AgentDrivingMisShapeTests: XCTestCase {
    func testVerbFirstDrivingMisShapesRefuseWithTheDrivingVerb() {
        XCTAssertEqual(Tob.agentDrivingMisShape(["agent", "stop", "qwen38"]), "stop")
        XCTAssertEqual(Tob.agentDrivingMisShape(["agent", "send", "hi"]), "send")
        XCTAssertEqual(Tob.agentDrivingMisShape(["agent", "do", "quest", "q-1"]), "do")
    }

    func testNameFirstDrivingAndReadsAreNotMisShaped() {
        XCTAssertNil(Tob.agentDrivingMisShape(["agent", "flint", "stop"]))
        XCTAssertNil(Tob.agentDrivingMisShape(["agent", "flint", "do", "quest", "q-1"]))
        XCTAssertNil(Tob.agentDrivingMisShape(["agent", "status"]))
        XCTAssertNil(Tob.agentDrivingMisShape(["quest", "list"]))
        XCTAssertNil(Tob.agentDrivingMisShape(["agent"]))
    }
}
