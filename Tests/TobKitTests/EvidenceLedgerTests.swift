import ArgumentParser
import Foundation
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import TobKit
@testable import tob

/// party-cast-1 build step "XP award kinds from records" — the evidence-ledger
/// first slice: the append-only hash chain, the v1 award kinds, the award math,
/// the panel's ledger read and the `tob ledger` writer commands.
final class EvidenceLedgerTests: XCTestCase {

    // MARK: - the append-only hash chain

    func testAppendBuildsAValidHashChain() throws {
        let root = try self.ledgerRoot()
        let ledger = EvidenceLedger(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        let first = try ledger.append(actor: "flint", kind: "completion", claim: "flint shipped the party cast", evidence: "chough:2026-11-27-party-cast-1")
        let second = try ledger.append(actor: "qwen38", kind: "review_verdict", claim: "round 1 verdict delivered", evidence: "review:2026-11-27-party-cast-1")

        XCTAssertEqual(first.seq, 1)
        XCTAssertEqual(second.seq, 2)
        XCTAssertEqual(first.prevHash, EvidenceLedger.genesisHash())
        XCTAssertEqual(second.prevHash, EvidenceLedger.hash(of: first))

        let events = try ledger.loadEvents()
        XCTAssertEqual(events.map { $0.seq }, [1, 2])
        XCTAssertEqual(events.map { $0.actor }, ["flint", "qwen38"])
        XCTAssertEqual(events.map { $0.kind }, ["completion", "review_verdict"])
        XCTAssertEqual(events.map { $0.evidence }, ["chough:2026-11-27-party-cast-1", "review:2026-11-27-party-cast-1"])
        XCTAssertEqual(events.map { $0.witness }, [EvidenceLedger.witness(), EvidenceLedger.witness()])
    }

    func testLoadRefusesATamperedChainAndAppendRefusesToContinue() throws {
        let root = try self.ledgerRoot()
        let ledger = EvidenceLedger(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        _ = try ledger.append(actor: "flint", kind: "completion", claim: "flint shipped the party cast", evidence: "chough:2026-11-27-party-cast-1")
        let events = try ledger.loadEvents()
        XCTAssertEqual(events.count, 1)

        // Tamper with the row's claim behind the writer's back.
        let url = EvidenceLedger.eventsURL(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        let tampered: [String: Any] = [
            "seq": 1,
            "ts": "2026-11-27T22:18:04Z",
            "actor": "flint",
            "kind": "completion",
            "claim": "tampered",
            "evidence": "chough:2026-11-27-party-cast-1",
            "witness": "tob/0.3.1",
            "prev_hash": "0000000000000000000000000000000000000000000000000000000000000000",
        ]
        let tamperedData = try JSONSerialization.data(withJSONObject: tampered, options: [.sortedKeys])
        try tamperedData.write(to: url, options: [])

        XCTAssertThrowsError(try ledger.loadEvents()) { error in
            guard let chainBreak = error as? EvidenceLedgerError, case .chainBreak = chainBreak else {
                return XCTFail("the tampered ledger must fail with a chainBreak, got \(error)")
            }
            XCTAssertTrue(chainBreak.description.contains("prev_hash"), "the break is the prev_hash mismatch: \(chainBreak)")
        }

        // The writer refuses to append onto a broken chain — it never truncates.
        XCTAssertThrowsError(try ledger.append(actor: "flint", kind: "completion", claim: "again", evidence: "chough:2026-11-27-party-cast-1")) { error in
            guard let ledgerError = error as? EvidenceLedgerError, case .chainBreak = ledgerError else {
                return XCTFail("the refused append is a chainBreak, got \(error)")
            }
        }
    }

    // MARK: - refusals

    func testAppendRefusesMissingClaimEvidenceAndActor() throws {
        let root = try self.ledgerRoot()
        let ledger = EvidenceLedger(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))

        XCTAssertThrowsError(try ledger.append(actor: "flint", kind: "completion", claim: "", evidence: "chough:2026-11-27-party-cast-1")) { error in
            guard let ledgerError = error as? EvidenceLedgerError, case .missingClaim = ledgerError else { return XCTFail("expected missingClaim, got \(error)") }
        }
        XCTAssertThrowsError(try ledger.append(actor: "", kind: "completion", claim: "shipped", evidence: "chough:2026-11-27-party-cast-1")) { error in
            guard let ledgerError = error as? EvidenceLedgerError, case .missingActor = ledgerError else { return XCTFail("expected missingActor, got \(error)") }
        }
        XCTAssertThrowsError(try ledger.append(actor: "flint", kind: "completion", claim: "shipped", evidence: "")) { error in
            guard let ledgerError = error as? EvidenceLedgerError, case .missingEvidence = ledgerError else { return XCTFail("expected missingEvidence (no citation no award), got \(error)") }
        }
        XCTAssertEqual(try ledger.loadEvents().count, 0, "a refused append wrote nothing")
    }

    func testAppendRefusesUnknownKind() throws {
        let root = try self.ledgerRoot()
        let ledger = EvidenceLedger(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        XCTAssertThrowsError(try ledger.append(actor: "flint", kind: "bogus", claim: "shipped", evidence: "chough:1")) { error in
            guard let ledgerError = error as? EvidenceLedgerError, case .unknownKind(let kind) = ledgerError else { return XCTFail("expected unknownKind, got \(error)") }
            XCTAssertEqual(kind, "bogus")
        }
    }

    // MARK: - awards

    func testAwardsDedupOneAwardPerBeneficiaryKindWorkItem() throws {
        let root = try self.ledgerRoot()
        let ledger = EvidenceLedger(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        _ = try ledger.append(actor: "flint", kind: "completion", claim: "one", evidence: "chough:2026-11-27-party-cast-1")
        _ = try ledger.append(actor: "flint", kind: "completion", claim: "one again", evidence: "chough:2026-11-27-party-cast-1")
        let deduped = EvidenceAwards.awards(forEvents: try ledger.loadEvents())
        XCTAssertEqual(deduped.count, 1, "the same beneficiary+kind+work item twice earns one award")

        _ = try ledger.append(actor: "flint", kind: "completion", claim: "two", evidence: "chough:2026-11-27-party-cast-2")
        let two = EvidenceAwards.awards(forEvents: try ledger.loadEvents())
        XCTAssertEqual(two.count, 2, "a different work item is a different award")
    }

    func testAwardMathPerActorAndKind() throws {
        let base = EvidenceLedgerEvent(seq: 1, ts: "2026-11-27T22:18:04Z", actor: "flint", kind: "completion", claim: "flint shipped", evidence: "chough:2026-11-27-party-cast-1", witness: EvidenceLedger.witness(), prevHash: EvidenceLedger.genesisHash())
        let second = EvidenceLedgerEvent(seq: 2, ts: "2026-11-27T22:19:04Z", actor: "qwen38", kind: "review_verdict", claim: "verdict delivered", evidence: "review:2026-11-27-party-cast-1", witness: EvidenceLedger.witness(), prevHash: EvidenceLedger.hash(of: base))
        let third = EvidenceLedgerEvent(seq: 3, ts: "2026-11-27T22:20:04Z", actor: "qwen38", kind: "scorecard_sample", claim: "scored", evidence: "scorecard:docs/evidence/flint-scores.jsonl:9:2026-11-21 10:05", witness: EvidenceLedger.witness(), prevHash: EvidenceLedger.hash(of: second))
        let awards = EvidenceAwards.awards(forEvents: [base, second, third])
        XCTAssertEqual(awards.count, 3)
        XCTAssertEqual(awards.filter { $0.kind == "completion" }.reduce(0) { $0 + $1.value }, 40, "completion is 40xp")
        XCTAssertEqual(awards.filter { $0.kind == "review_verdict" }.reduce(0) { $0 + $1.value }, 15, "review_verdict is 15xp")
        XCTAssertEqual(awards.filter { $0.kind == "scorecard_sample" }.reduce(0) { $0 + $1.value }, 0, "scorecard_sample is 0xp and feeds stats, not xp")
        XCTAssertEqual(awards.filter { $0.beneficiary == "flint" && $0.kind == "completion" }.reduce(0) { $0 + $1.value }, 40)
        XCTAssertEqual(awards.filter { $0.beneficiary == "qwen38" && $0.kind == "review_verdict" }.reduce(0) { $0 + $1.value }, 15)
    }

    func testHonestEmptyLedgerYieldsNoAwards() throws {
        let root = try self.ledgerRoot()
        let ledger = EvidenceLedger(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        let events = try ledger.loadEvents()
        XCTAssertEqual(events.count, 0)
        XCTAssertTrue(EvidenceAwards.awards(forEvents: events).isEmpty)
    }

    func testOldReceiptClaimBeforeTheEmDashYieldsTheClaimWithoutTheEvidenceId() {
        let split = EvidenceLedger.claimAndEvidence(of: "flint shipped the party cast — chough:2026-11-27-party-cast-1")
        XCTAssertEqual(split.claim, "flint shipped the party cast")
        XCTAssertEqual(split.evidence, "chough:2026-11-27-party-cast-1")
        let bare = EvidenceLedger.claimAndEvidence(of: "flint shipped the party cast")
        XCTAssertEqual(bare.claim, "flint shipped the party cast")
        XCTAssertNil(bare.evidence)
    }

    // MARK: - the character panel reads the ledger

    func testCharacterComputeXPFromLedgerAwards() throws {
        let flint = Character(id: "flint", displayName: "Flint", glyph: "⚒", modelId: "omlx/flint-oQ4e", seat: "flint")
        let events: [EvidenceLedgerEvent] = [
            EvidenceLedgerEvent(seq: 1, ts: "2026-11-27T22:18:04Z", actor: "flint", kind: "completion", claim: "flint shipped", evidence: "chough:2026-11-27-party-cast-1", witness: EvidenceLedger.witness(), prevHash: EvidenceLedger.genesisHash()),
        ]
        let source = CharacterSource(scorecardPath: "/tmp/flint-scores.jsonl", rowCount: 9)
        let state = CharacterCompute.state(character: flint, rows: [], source: source, ledgerEvents: events)
        XCTAssertEqual(state.xp, 40, "the ledger completion award drives the panel's xp")
        XCTAssertEqual(state.tasksCompleted, 1)
        XCTAssertEqual(state.level, 0)
        XCTAssertEqual(state.xpNext, 100)
    }

    func testAgentStatusSourcesLineGainsTheLedgerWhenRowsExist() async throws {
        let root = try self.ledgerRoot()
        let ledger = EvidenceLedger(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        _ = try ledger.append(actor: "flint", kind: "completion", claim: "flint shipped the party cast", evidence: "chough:2026-11-27-party-cast-1")
        let output = try await self.withEnv(["LC_ALL": "en_US.UTF-8", "TOB_LEDGER": root, "TOB_SEATS": try self.flintSeatsConfig()]) {
            try await self.runAgentStatusCapture([])
        }
        XCTAssertTrue(output.contains("ledger: "), "the sources line gains the ledger when rows exist: \(output)")
    }

    // MARK: - the `tob ledger` writer commands

    func testLedgerAddAndListRoundTripThroughTheRealHandler() async throws {
        let root = try self.ledgerRoot()
        let added = try await self.withEnv(["TOB_LEDGER": root]) {
            try await self.runLedgerAddCapture(["flint", "completion", "--claim", "flint shipped the party cast", "--evidence", "chough:2026-11-27-party-cast-1"])
        }
        XCTAssertTrue(added.contains("appended ledger seq 1"), "the add report names the seq: \(added)")

        let listed = try await self.withEnv(["TOB_LEDGER": root]) {
            try await self.runLedgerListCapture([])
        }
        XCTAssertTrue(listed.contains("seq 1 kind completion"), "the list prints the appended event: \(listed)")

        let json = try await self.withEnv(["TOB_LEDGER": root]) {
            try await self.runLedgerListCapture(["--json"])
        }
        XCTAssertTrue(json.contains("chough:2026-11-27-party-cast-1"), "the json list is one sorted-key JSON object: \(json)")
    }

    // MARK: - cross-process concurrency

    /// Two ledger instances appending concurrently on the same dir keep the
    /// chain intact: the cross-process flock serialises the load → compute seq /
    /// prev_hash → append sequence, so no event is lost and no torn row lands.
    func testConcurrentLedgerAppendsFromTwoInstancesKeepTheChainIntact() throws {
        let root = try self.ledgerRoot()
        let home = URL(fileURLWithPath: "/tmp", isDirectory: true)
        let ledgerA = EvidenceLedger(env: root, home: home)
        let ledgerB = EvidenceLedger(env: root, home: home)
        let recorder = LedgerAppendRecorder()

        DispatchQueue.concurrentPerform(iterations: 8) { index in
            let ledger: EvidenceLedger = index % 2 == 0 ? ledgerA : ledgerB
            do {
                _ = try ledger.append(
                    actor: index % 2 == 0 ? "flint" : "qwen38",
                    kind: index % 2 == 0 ? "completion" : "review_verdict",
                    claim: "concurrent award \(index)",
                    evidence: "chough:2026-11-27-party-cast-1"
                )
            } catch {
                recorder.record("append \(index) failed: \(error)")
            }
        }

        let events = try ledgerA.loadEvents()
        XCTAssertEqual(events.count, 8, "all concurrent appends landed on the shared chain (no lost event): \(recorder.recordedMessages)")
        XCTAssertEqual(events.map { $0.seq }, Array(1...8))
        var prevHash = EvidenceLedger.genesisHash()
        for event in events {
            XCTAssertEqual(event.prevHash, prevHash, "the chain holds at seq \(event.seq)")
            prevHash = EvidenceLedger.hash(of: event)
        }
    }

    /// A thread-safe recorder for failures surfaced from concurrent test work.
    private final class LedgerAppendRecorder: @unchecked Sendable {
        private let lock = NSLock()
        private var messages: [String] = []

        func record(_ message: String) {
            lock.lock()
            messages.append(message)
            lock.unlock()
        }

        var recordedMessages: [String] {
            lock.lock()
            defer { lock.unlock() }
            return messages
        }
    }

    // MARK: - helpers

    private func ledgerRoot() throws -> String {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-evidence-ledger-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.path
    }

    private func flintSeatsConfig() throws -> String {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-evidence-ledger-seats-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("seats.toml", isDirectory: false)
        let text = """
        [seats.flint]
        harness = "herdr"
        template = "flint-worker"
        model = "omlx/flint-oQ4e"
        provider = "omlx"
        """
        try text.write(to: url, atomically: true, encoding: .utf8)
        return url.path
    }

    private func withEnv(_ vars: [String: String?], _ body: () async throws -> String) async throws -> String {
        var saved: [String: String?] = [:]
        for (name, value) in vars {
            saved[name] = getenv(name).map { String(cString: $0) }
            if let value { setenv(name, value, 1) } else { unsetenv(name) }
        }
        defer {
            for (name, value) in saved {
                if let value { setenv(name, value, 1) } else { unsetenv(name) }
            }
        }
        return try await body()
    }

    private func runAgentStatusCapture(_ arguments: [String]) async throws -> String {
        let command = try AgentStatus.parseAsRoot(arguments)
        if var asyncCommand = command as? AsyncParsableCommand {
            return try await captureStdout { try await asyncCommand.run() }
        }
        return ""
    }

    private func runLedgerAddCapture(_ arguments: [String]) async throws -> String {
        let command = try LedgerAdd.parseAsRoot(arguments)
        if var asyncCommand = command as? AsyncParsableCommand {
            return try await captureStdout { try await asyncCommand.run() }
        }
        return ""
    }

    private func runLedgerListCapture(_ arguments: [String]) async throws -> String {
        let command = try LedgerList.parseAsRoot(arguments)
        if var asyncCommand = command as? AsyncParsableCommand {
            return try await captureStdout { try await asyncCommand.run() }
        }
        return ""
    }

    private func captureStdout(_ body: () async throws -> Void) async throws -> String {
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
            try await body()
            fflush(stdout)
            dup2(savedStdout, STDOUT_FILENO)
            close(fds[1])
            fds[1] = -1
            let data = try FileHandle(fileDescriptor: fds[0], closeOnDealloc: false).readDataToEndOfFile()
            return String(data: data, encoding: .utf8) ?? ""
        } catch {
            throw error
        }
    }
}
