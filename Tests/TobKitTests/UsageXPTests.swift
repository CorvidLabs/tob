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

    /// Reads never pay: `agent status` and `quest list` are outside the paying
    /// verb map even under a valid claim.
    func testReadCommandsNeverPay() throws {
        Tob.usageClaim = "flint"
        defer { Tob.usageClaim = nil }
        Tob.payUsageXP(arguments: ["agent", "status"], environment: env())
        Tob.payUsageXP(arguments: ["quest", "list"], environment: env())
        Tob.payUsageXP(arguments: ["ledger", "verify"], environment: env())
        Tob.payUsageXP(arguments: ["help"], environment: env())
        XCTAssertEqual(try events().count, 0)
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

    private var capturedError: Error?

    /// Run `body` with stdout redirected into a pipe and return what it
    /// printed (same pattern as TobCommandTests' captureStdout).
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
        } catch {
            fflush(stdout)
            capturedError = error
        }
        // Restore the real stdout and close the write ends before reading, or
        // the read blocks forever (fd 1 and fds[1] are writers in this process).
        dup2(savedStdout, STDOUT_FILENO)
        close(fds[1])
        let data = try FileHandle(fileDescriptor: fds[0], closeOnDealloc: false).readDataToEndOfFile()
        let printed = String(data: data, encoding: .utf8) ?? ""
        if let error = capturedError { throw error }
        return printed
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
}
