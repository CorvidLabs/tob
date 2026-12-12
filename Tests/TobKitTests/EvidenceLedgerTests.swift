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
///
/// LEDGER v2 (agent-safety-1 change scope 3, REQ-core-38): the explicit work
/// item keys the dedup, the stored head hash is verified by `tob ledger verify`,
/// each line is hashed as written, a torn final line is repaired without silent
/// rewrite, award sizes are fixed in the binary, and `tob ledger add` is gone.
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
            "work_item": "chough:2026-11-27-party-cast-1",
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

    // MARK: - the stored head hash and `tob ledger verify`

    /// The four tamper classes the stored head hash exists to catch: a last-row
    /// edit, a truncation, a forged appended row and a whole-file replacement.
    func testVerifyCatchesTheFourTamperClasses() throws {
        let root = try self.ledgerRoot()
        let ledger = EvidenceLedger(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        _ = try ledger.append(actor: "flint", kind: "completion", claim: "flint shipped the party cast", evidence: "chough:2026-11-27-party-cast-1")
        _ = try ledger.append(actor: "qwen38", kind: "review_verdict", claim: "round 1 verdict delivered", evidence: "review:2026-11-27-party-cast-1")

        // The clean chain verifies against the stored head.
        let clean = try ledger.verify()
        XCTAssertEqual(clean.count, 2)

        let url = EvidenceLedger.eventsURL(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        let events = try ledger.loadEvents()
        let line1 = EvidenceLedger.line(of: events[0])
        let line2 = EvidenceLedger.line(of: events[1])

        // 1. A last-row edit: the stored head no longer matches the recomputed
        //    head of the edited row.
        var row2: [String: Any] = try JSONSerialization.jsonObject(with: Data(line2.utf8)) as! [String: Any]
        row2["claim"] = "tampered"
        let tamperedData = try JSONSerialization.data(withJSONObject: row2, options: [.sortedKeys])
        let tamperedLine = String(data: tamperedData, encoding: .utf8) ?? line2
        try "\(line1)\n\(tamperedLine)\n".write(to: url, atomically: true, encoding: .utf8)
        XCTAssertThrowsError(try ledger.verify()) { error in
            guard let headMismatch = error as? EvidenceLedgerError, case .headMismatch = headMismatch else {
                return XCTFail("the last-row edit must fail the verify with a headMismatch, got \(error)")
            }
        }

        // 2. A truncation: the stored head (the last row's hash) no longer matches
        //    the recomputed head of the surviving prefix.
        try "\(line1)\n".write(to: url, atomically: true, encoding: .utf8)
        XCTAssertThrowsError(try ledger.verify()) { error in
            guard let headMismatch = error as? EvidenceLedgerError, case .headMismatch = headMismatch else {
                return XCTFail("the truncation must fail the verify with a headMismatch, got \(error)")
            }
        }

        // 3. A forged appended row: it chains correctly, but the stored head was
        //    never advanced past it, so the head check refuses the file.
        let forged = """
        {"actor":"qwen38","claim":"forged","evidence":"review:2026-11-27-party-cast-1","kind":"review_verdict","prev_hash":"\(EvidenceLedger.hash(of: events[1]))","seq":3,"ts":"2026-11-27T22:20:04Z","witness":"\(EvidenceLedger.witness())"}
        """
        try "\(line1)\n\(line2)\n\(forged)\n".write(to: url, atomically: true, encoding: .utf8)
        XCTAssertThrowsError(try ledger.verify()) { error in
            guard let headMismatch = error as? EvidenceLedgerError, case .headMismatch = headMismatch else {
                return XCTFail("the forged append must fail the verify with a headMismatch, got \(error)")
            }
        }

        // 4. A whole-file replacement: the recomputed head no longer matches the
        //    stored head.
        let replacement: [String: Any] = [
            "seq": 1,
            "ts": "2026-11-27T22:18:04Z",
            "actor": "flint",
            "kind": "completion",
            "work_item": "chough:2026-11-27-party-cast-1",
            "claim": "replaced",
            "evidence": "chough:2026-11-27-party-cast-1",
            "witness": EvidenceLedger.witness(),
            "prev_hash": EvidenceLedger.genesisHash(),
        ]
        let replacementData = try JSONSerialization.data(withJSONObject: replacement, options: [.sortedKeys])
        try replacementData.write(to: url, options: [])
        XCTAssertThrowsError(try ledger.verify()) { error in
            guard let headMismatch = error as? EvidenceLedgerError, case .headMismatch = headMismatch else {
                return XCTFail("the whole-file replacement must fail the verify with a headMismatch, got \(error)")
            }
        }
    }

    /// The stored head hash: after a clean append it holds the last row's hash,
    /// and it is what an append keeps in step.
    func testHeadHashIsStoredAndKeptInStepByAppend() throws {
        let root = try self.ledgerRoot()
        let home = URL(fileURLWithPath: "/tmp", isDirectory: true)
        let ledger = EvidenceLedger(env: root, home: home)
        XCTAssertEqual(try ledger.readHead(), EvidenceLedger.genesisHash(), "an empty ledger's head is the genesis hash")
        _ = try ledger.append(actor: "flint", kind: "completion", claim: "flint shipped the party cast", evidence: "chough:2026-11-27-party-cast-1")
        let events = try ledger.loadEvents()
        XCTAssertEqual(try ledger.readHead(), EvidenceLedger.hash(of: events[0]), "the stored head is the last row's hash after an append")
    }

    /// F2 (v0.4.0 review HIGH): a write whose stored head does not match the
    /// recomputed chain refuses loudly and leaves the ledger files alone — the
    /// stored head is the anchor the next row chains from, so a tampered chain
    /// can never be quietly adopted by the next pay. All three tamper ways (a
    /// last-row edit, a truncation, a forged append) end with the verify still
    /// failing after the refused write.
    func testWriteRefusesLoudlyWhenStoredHeadMismatchAndVerifyStillFails() throws {
        let root = try self.ledgerRoot()
        let home = URL(fileURLWithPath: "/tmp", isDirectory: true)
        let ledger = EvidenceLedger(env: root, home: home)
        _ = try ledger.append(actor: "flint", kind: "completion", claim: "flint shipped the party cast", evidence: "chough:2026-11-27-party-cast-1")
        _ = try ledger.append(actor: "qwen38", kind: "review_verdict", claim: "round 1 verdict delivered", evidence: "review:2026-11-27-party-cast-1")
        let events = try ledger.loadEvents()
        let line1 = EvidenceLedger.line(of: events[0])
        let line2 = EvidenceLedger.line(of: events[1])
        let eventsURL = EvidenceLedger.eventsURL(env: root, home: home)

        // Tamper way 1: a last-row edit leaves the stored head stale.
        var row2: [String: Any] = try JSONSerialization.jsonObject(with: Data(line2.utf8)) as! [String: Any]
        row2["claim"] = "tampered"
        let tamperedLine = String(data: try JSONSerialization.data(withJSONObject: row2, options: [.sortedKeys]), encoding: .utf8) ?? line2
        try "\(line1)\n\(tamperedLine)\n".write(to: eventsURL, atomically: true, encoding: .utf8)
        XCTAssertThrowsError(try ledger.verify())
        XCTAssertThrowsError(try ledger.recordCompletion(actor: "flint", workItem: "q-12", claim: "quest q-12 settled by flint", evidence: "quest q-12")) { error in
            guard let headMismatch = error as? EvidenceLedgerError, case .headMismatch = headMismatch else {
                return XCTFail("the write onto a stale head must be refused with a headMismatch, got \(error)")
            }
        }

        // Tamper way 2: a truncation leaves the stored head stale too.
        try "\(line1)\n".write(to: eventsURL, atomically: true, encoding: .utf8)
        XCTAssertThrowsError(try ledger.verify())
        XCTAssertThrowsError(try ledger.recordCompletion(actor: "flint", workItem: "q-13", claim: "quest q-13 settled by flint", evidence: "quest q-13")) { error in
            guard let headMismatch = error as? EvidenceLedgerError, case .headMismatch = headMismatch else {
                return XCTFail("the write onto a truncated chain must be refused with a headMismatch, got \(error)")
            }
        }

        // Tamper way 3: a forged appended row that chains correctly is still not
        // the stored head — the write must refuse and the verify must keep failing.
        let forged = "{\"actor\":\"qwen38\",\"claim\":\"forged\",\"evidence\":\"review:2026-11-27-party-cast-1\",\"kind\":\"review_verdict\",\"prev_hash\":\"\(EvidenceLedger.hash(of: events[1]))\",\"seq\":3,\"ts\":\"2026-11-27T22:20:04Z\",\"witness\":\"\(EvidenceLedger.witness())\",\"witnessed\":true,\"work_item\":\"review:2026-11-27-party-cast-1\"}\n"
        try "\(line1)\n\(line2)\n\(forged)".write(to: eventsURL, atomically: true, encoding: .utf8)
        XCTAssertThrowsError(try ledger.verify())
        XCTAssertThrowsError(try ledger.recordUsage(actor: "flint", workItem: "usage:quest-log:q-12")) { error in
            guard let headMismatch = error as? EvidenceLedgerError, case .headMismatch = headMismatch else {
                return XCTFail("the write onto a forged chain must be refused with a headMismatch, got \(error)")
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

    func testAwardMathPerActorAndKind() {
        let base = EvidenceLedgerEvent(seq: 1, ts: "2026-11-27T22:18:04Z", actor: "flint", kind: "completion", workItem: "chough:2026-11-27-party-cast-1", claim: "flint shipped", evidence: "chough:2026-11-27-party-cast-1", witness: EvidenceLedger.witness(), prevHash: EvidenceLedger.genesisHash())
        let second = EvidenceLedgerEvent(seq: 2, ts: "2026-11-27T22:19:04Z", actor: "qwen38", kind: "review_verdict", workItem: "review:2026-11-27-party-cast-1", claim: "verdict delivered", evidence: "review:2026-11-27-party-cast-1", witness: EvidenceLedger.witness(), prevHash: EvidenceLedger.hash(of: base))
        let third = EvidenceLedgerEvent(seq: 3, ts: "2026-11-27T22:20:04Z", actor: "qwen38", kind: "scorecard_sample", workItem: "scorecard:docs/evidence/flint-scores.jsonl:9:2026-11-21 10:05", claim: "scored", evidence: "scorecard:docs/evidence/flint-scores.jsonl:9:2026-11-21 10:05", witness: EvidenceLedger.witness(), prevHash: EvidenceLedger.hash(of: second))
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

    /// A legacy row (no explicit `work_item`) decodes with the evidence as the
    /// work item, so an old receipt still yields its claim without a re-keying.
    func testLegacyLedgerRowWithoutWorkItemDecodesThroughTheEvidenceSlot() throws {
        let root = try self.ledgerRoot()
        let ledger = EvidenceLedger(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        _ = try ledger.append(actor: "flint", kind: "completion", claim: "flint shipped the party cast", evidence: "chough:2026-11-27-party-cast-1")
        let events = try ledger.loadEvents()
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0].workItem, "chough:2026-11-27-party-cast-1")
        XCTAssertEqual(events[0].evidence, "chough:2026-11-27-party-cast-1")
    }

    // MARK: - F10: a witnessed settle wins over an earlier bare row

    /// A no-alias xp config: the shipped map aliases flint → bonsai, and these
    /// unit tests exercise the award math for a character whose ledger actor
    /// is its own id. (The alias path is pinned in XpSourcesTests.)
    private let noAliasXP = {
        var xp = XpSourcesConfig.default
        xp.names = [:]
        return xp
    }()

    /// F10 (Leif-confirmed): a witnessed settle wins over an earlier bare
    /// (unwitnessed) row for the same (beneficiary, kind, work item) — the
    /// panel's award and the XP it feeds agree.
    func testWitnessedSettleWinsOverEarlierBareRowForTheSameWorkItem() throws {
        let flint = Character(id: "flint", displayName: "Flint", glyph: "\u{2695}", modelId: "omlx/flint-oQ4e", seat: "flint")
        let bare = EvidenceLedgerEvent(seq: 1, ts: "2026-11-27T22:18:04Z", actor: "flint", kind: "completion", workItem: "chough:2026-11-27-party-cast-1", claim: "unwitnessed", evidence: "chough:2026-11-27-party-cast-1", witness: EvidenceLedger.witness(), prevHash: EvidenceLedger.genesisHash(), witnessed: false)
        let settle = EvidenceLedgerEvent(seq: 2, ts: "2026-11-27T22:20:04Z", actor: "flint", kind: "completion", workItem: "chough:2026-11-27-party-cast-1", claim: "flint shipped the party cast", evidence: "chough:2026-11-27-party-cast-1", witness: EvidenceLedger.witness(), prevHash: EvidenceLedger.hash(of: bare), witnessed: true)
        let awards = EvidenceAwards.awards(forEvents: [bare, settle], xp: noAliasXP)
        XCTAssertEqual(awards.count, 1)
        XCTAssertEqual(awards[0].value, 40, "the witnessed settle pays, not the earlier bare row")
        let source = CharacterSource(scorecardPath: "/tmp/flint-scores.jsonl", rowCount: 0)
        let state = CharacterCompute.state(character: flint, rows: [], source: source, ledgerEvents: [bare, settle], xpSources: noAliasXP)
        XCTAssertEqual(state.xp, 40, "the panel's XP agrees with the winning award")
    }

    // MARK: - awards are fixed in the binary

    func testAwardSizesAreFixedInTheBinary() throws {
        let raised = try CharacterConfig(completionAward: 99, reviewVerdictAward: 30)
        XCTAssertEqual(EvidenceLedger.awardValue(forKind: "completion", config: raised), 40, "the award size is fixed in the binary, not read from a profile")
        XCTAssertEqual(EvidenceLedger.awardValue(forKind: "review_verdict", config: raised), 15)
        XCTAssertEqual(EvidenceLedger.awardValue(forKind: "scorecard_sample", config: raised), 0)
        XCTAssertEqual(EvidenceLedger.completionAward, 40)
        XCTAssertEqual(EvidenceLedger.reviewVerdictAward, 15)
        XCTAssertEqual(EvidenceLedger.scorecardSampleAward, 0)
        XCTAssertEqual(EvidenceLedger.usageAward, 2, "the usage award is fixed in the binary (REQ-core-41)")
        XCTAssertEqual(EvidenceLedger.usageDailyCap, 0, "Leif, 2026-12-11: the binary fallback default is no cap — a caller that omits the argument cannot quietly re-lock usage")
        XCTAssertEqual(EvidenceLedger.knownKinds().count, 4)
        XCTAssertFalse(EvidenceLedger.isKnownKind("bogus"))
    }

    // MARK: - the character panel reads the ledger

    func testCharacterComputeXPFromLedgerAwards() throws {
        let flint = Character(id: "flint", displayName: "Flint", glyph: "⚒", modelId: "omlx/flint-oQ4e", seat: "flint")
        let events: [EvidenceLedgerEvent] = [
            EvidenceLedgerEvent(seq: 1, ts: "2026-11-27T22:18:04Z", actor: "flint", kind: "completion", workItem: "chough:2026-11-27-party-cast-1", claim: "flint shipped", evidence: "chough:2026-11-27-party-cast-1", witness: EvidenceLedger.witness(), prevHash: EvidenceLedger.genesisHash()),
        ]
        let source = CharacterSource(scorecardPath: "/tmp/flint-scores.jsonl", rowCount: 9)
        let state = CharacterCompute.state(character: flint, rows: [], source: source, ledgerEvents: events, xpSources: noAliasXP)
        XCTAssertEqual(state.xp, 40, "the ledger completion award drives the panel's xp")
        XCTAssertEqual(state.tasksCompleted, 1)
        XCTAssertEqual(state.level, 1, "40 xp on the default classic curve is level 1")
        XCTAssertEqual(state.xpNext, 83)
    }

    /// One task cannot pay twice across the ledger + scorecard union: the same
    /// (beneficiary, kind, work item) arriving from both sources is one award.
    func testDedupOnWorkItemAcrossLedgerAndScorecardUnion() throws {
        let flint = Character(id: "flint", displayName: "Flint", glyph: "⚒", modelId: "omlx/flint-oQ4e", seat: "flint")
        let source = CharacterSource(scorecardPath: "/tmp/flint-scores.jsonl", rowCount: 1)
        let rows: [ScorecardRow] = [
            ScorecardRow(ts: "2026-11-27 22:18:04", role: "worker", task: "agent-safety-1-ledger", scores: ScorecardScores(chough: 60)),
        ]
        let event = EvidenceLedgerEvent(seq: 1, ts: "2026-11-27T22:18:04Z", actor: "flint", kind: "completion", workItem: "agent-safety-1-ledger", claim: "flint shipped the ledger", evidence: "chough:2026-11-27-agent-safety-1", witness: EvidenceLedger.witness(), prevHash: EvidenceLedger.genesisHash())
        let state = CharacterCompute.state(character: flint, rows: rows, source: source, ledgerEvents: [event])
        XCTAssertEqual(state.xp, 40, "the ledger event and the scorecard row for one work item dedup to a single award")
        XCTAssertEqual(state.tasksCompleted, 1)
    }

    func testAgentStatusSourcesLineGainsTheLedgerWhenRowsExist() async throws {
        let root = try self.ledgerRoot()
        let ledger = EvidenceLedger(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        _ = try ledger.append(actor: "flint", kind: "completion", claim: "flint shipped the party cast", evidence: "chough:2026-11-27-party-cast-1")
        let output = try await self.withEnv(["LC_ALL": "en_US.UTF-8", "TOB_LEDGER": root, "TOB_SEATS": try self.flintSeatsConfig()]) {
            try await self.runAgentStatusCapture([])
        }
        XCTAssertTrue(output.contains("ledger: "), "the sources line gains the ledger when rows exist: \(output)")
        XCTAssertTrue(output.contains("unverified"), "the sources line says unverified until evidence is cross-checked: \(output)")
    }

    // MARK: - the `tob ledger` command surface

    func testLedgerListRoundTripsTheAppendedEventThroughTheRealHandler() async throws {
        let root = try self.ledgerRoot()
        let ledger = EvidenceLedger(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        _ = try ledger.append(actor: "flint", kind: "completion", claim: "flint shipped the party cast", evidence: "chough:2026-11-27-party-cast-1")

        let listed = try await self.withEnv(["TOB_LEDGER": root]) {
            try await self.runLedgerListCapture([])
        }
        XCTAssertTrue(listed.contains("seq 1 kind completion"), "the list prints the appended event: \(listed)")

        let json = try await self.withEnv(["TOB_LEDGER": root]) {
            try await self.runLedgerListCapture(["--json"])
        }
        XCTAssertTrue(json.contains("chough:2026-11-27-party-cast-1"), "the json list is one sorted-key JSON object: \(json)")
    }

    func testLedgerAddIsGone() async throws {
        // LEDGER v2: `tob ledger add` is removed — tob is the only writer. The
        // command must no longer resolve; an unknown subcommand is refused.
        let arguments = ["add", "flint", "completion", "--claim", "flint shipped the party cast", "--evidence", "chough:2026-11-27-party-cast-1"]
        XCTAssertThrowsError(try Ledger.parseAsRoot(arguments)) { error in
            // The refusal is the expected answer: the add subcommand is gone.
            XCTAssertNotNil(error)
        }
    }

    // MARK: - source 4: the gh CI green-run reader and pay

    /// SOURCE 4: the `gh run list --json` payload is parsed leniently — only the
    /// green runs are green, an unparseable or partial payload yields no green
    /// run rather than a crash or an invented one.
    func testGreenRunsParseLenientlyAndOnlyGreenRunsAreGreen() {
        let green = EvidenceLedger.greenRuns(in: "[{\"databaseId\":1234,\"conclusion\":\"success\",\"headSha\":\"abc123\"}]")
        XCTAssertEqual(green.count, 1)
        XCTAssertTrue(EvidenceLedger.isGreen(green[0]))
        let mixed = EvidenceLedger.greenRuns(in: "[{\"databaseId\":1234,\"conclusion\":\"success\",\"headSha\":\"abc123\"},{\"databaseId\":1235,\"conclusion\":\"failure\",\"headSha\":\"def456\"}]")
        XCTAssertEqual(mixed.count, 2)
        XCTAssertTrue(EvidenceLedger.isGreen(mixed[0]))
        XCTAssertFalse(EvidenceLedger.isGreen(mixed[1]))
        XCTAssertEqual(EvidenceLedger.greenRuns(in: "not json at all"), [], "an unparseable payload yields no green run")
        let partial = EvidenceLedger.greenRuns(in: "[{\"databaseId\":1236}]")
        XCTAssertEqual(partial.count, 1)
        XCTAssertFalse(EvidenceLedger.isGreen(partial[0]), "a run without a conclusion is not green")
    }

    /// SOURCE 4: the CI green-run pay — a green run whose head delivered work pays
    /// the authoring seat once; a non-green run or a run without a delivered head
    /// pays nothing.
    func testCICreenRunPayIsNilForNonGreenRunsAndMissingHeads() {
        let green = EvidenceLedger.ciAward(beneficiary: "flint", greenRun: EvidenceLedger.EvidenceGreenRun(databaseId: 4242, conclusion: "success", headSha: "deadbeef"), kind: "completion")
        XCTAssertNotNil(green)
        XCTAssertEqual(green?.beneficiary, "flint")
        XCTAssertEqual(green?.kind, "completion")
        XCTAssertEqual(green?.workItem, "deadbeef")
        XCTAssertEqual(green?.value, EvidenceLedger.completionAward)
        XCTAssertEqual(green?.evidence, "ci:4242")
        XCTAssertNil(EvidenceLedger.ciAward(beneficiary: "flint", greenRun: EvidenceLedger.EvidenceGreenRun(databaseId: 4243, conclusion: "failure", headSha: "deadbeef"), kind: "completion"))
        XCTAssertNil(EvidenceLedger.ciAward(beneficiary: "flint", greenRun: EvidenceLedger.EvidenceGreenRun(databaseId: 4244, conclusion: "success", headSha: ""), kind: "completion"))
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
        XCTAssertEqual(try ledgerA.verify().count, 8, "the concurrent chain verifies against the stored head")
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

    // MARK: - xp-sources-1: SOURCES 1+2 — settled turns + witnessed-turn rule

    /// SOURCE 1 (xp-sources-1): the tob-only writer records a SETTLED completion —
    /// kind completion, fixed award (40), witnessed; the witness is tob/<version>.
    func testRecordCompletionAppendsTheWitnessedSettledCompletionRow() throws {
        let root = try self.ledgerRoot()
        let ledger = EvidenceLedger(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        let event = try ledger.recordCompletion(actor: "flint", workItem: "q-12", claim: "quest q-12 settled by flint", evidence: "quest q-12")

        let events = try ledger.loadEvents()
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0].kind, "completion")
        XCTAssertEqual(events[0].actor, "flint")
        XCTAssertEqual(events[0].workItem, "q-12")
        XCTAssertEqual(events[0].witnessed, true, "a settled do-quest records the witnessed completion")
        XCTAssertEqual(events[0].witness, EvidenceLedger.witness())
        XCTAssertEqual(EvidenceLedger.awardValue(forEvent: events[0]), 40, "the witnessed completion earns the fixed 40xp award")
        XCTAssertEqual(try ledger.verify().count, 1)
    }

    /// SOURCE 2 (xp-sources-1, the Leif-confirmed witnessed-turn rule): a bare
    /// sub-done with no witnessed turn records the 0-XP unwitnessed row — kind
    /// completion, unwitnessed award value (0), plainly marked unwitnessed.
    func testRecordUnwitnessedAppendsTheZeroXpUnwitnessedRow() throws {
        let root = try self.ledgerRoot()
        let ledger = EvidenceLedger(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        let event = try ledger.recordUnwitnessed(actor: "flint", workItem: "q-12")

        let events = try ledger.loadEvents()
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0].kind, "completion")
        XCTAssertEqual(events[0].witnessed, false, "a bare sub-done records the unwitnessed row")
        XCTAssertEqual(EvidenceLedger.awardValue(forEvent: events[0]), 0, "the unwitnessed row earns 0xp")
        XCTAssertEqual(EvidenceLedger.awardValue(forKind: "completion"), 40, "the fixed completion award stays 40 for witnessed rows")
        XCTAssertEqual(try ledger.verify().count, 1)
    }

    /// SOURCE 2: the witnessed-turn rule — a settled do-quest's witnessed completion
    /// lets the sub-done pay once through it (one award of the fixed 40xp); a bare
    /// sub-done without a witness records the unwitnessed row and earns nothing (see
    /// the unwitnessed and panel tests above).
    func testSettledDoQuestSubDonePaysOnceThroughTheWitnessedRow() throws {
        let root = try self.ledgerRoot()
        let ledger = EvidenceLedger(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        _ = try ledger.recordCompletion(actor: "flint", workItem: "q-12", claim: "quest q-12 settled by flint", evidence: "quest q-12")
        XCTAssertTrue(try QuestAwardRecorder.isWitnessed(ledger: ledger, seat: "flint", questId: "q-12"))
        let awards = EvidenceAwards.awards(forEvents: try ledger.loadEvents())
        XCTAssertEqual(awards.count, 1, "the settled do-quest pays once (one award per beneficiary+kind+work item)")
        XCTAssertEqual(awards[0].value, 40)
    }

    /// Double-done never double-pays: repeated settles for one seat and quest keep a
    /// single award, and a sub-done after a witnessed settle does not re-record or re-pay.
    func testDoubleDoneNeverDoublePays() throws {
        let root = try self.ledgerRoot()
        let ledger = EvidenceLedger(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        _ = try ledger.recordCompletion(actor: "flint", workItem: "q-12", claim: "quest q-12 settled by flint", evidence: "quest q-12")
        _ = try ledger.recordCompletion(actor: "flint", workItem: "q-12", claim: "quest q-12 settled by flint", evidence: "quest q-12")
        let awards = EvidenceAwards.awards(forEvents: try ledger.loadEvents())
        XCTAssertEqual(awards.count, 1, "a double-done never double-pays (dedup on beneficiary+kind+work item)")

        // The sub-done after the witnessed settle pays through the witnessed row and
        // records nothing new.
        XCTAssertTrue(try QuestAwardRecorder.isWitnessed(ledger: ledger, seat: "flint", questId: "q-12"))
        try QuestAwardRecorder.recordUnwitnessed(ledger: ledger, seat: "flint", questId: "q-12")
        XCTAssertEqual(EvidenceAwards.awards(forEvents: try ledger.loadEvents()).count, 1, "the sub-done after a witnessed settle does not re-pay")
    }

    /// The character panel (SOURCE 1+2): a witnessed completion pays the fixed 40xp
    /// once; a bare unwitnessed done pays 0 and never counts a task done.
    func testPanelPaysTheWitnessedCompletionOnceAndNotTheUnwitnessedOne() {
        let flint = Character(id: "flint", displayName: "Flint", glyph: "\u{2692}", modelId: "omlx/flint-oQ4e", seat: "flint")
        let source = CharacterSource(scorecardPath: "/tmp/flint-scores.jsonl", rowCount: 0)
        let witnessed = EvidenceLedgerEvent(
            seq: 1,
            ts: "2026-11-28T13:52:25Z",
            actor: "flint",
            kind: "completion",
            workItem: "q-12",
            claim: "quest q-12 settled by flint",
            evidence: "quest q-12",
            witness: EvidenceLedger.witness(),
            prevHash: EvidenceLedger.genesisHash(),
            witnessed: true
        )
        let state = CharacterCompute.state(character: flint, rows: [], source: source, ledgerEvents: [witnessed], xpSources: noAliasXP)
        XCTAssertEqual(state.xp, 40, "the witnessed settle pays the fixed completion award once")
        XCTAssertEqual(state.tasksCompleted, 1)

        let unwitnessed = EvidenceLedgerEvent(
            seq: 2,
            ts: "2026-11-28T13:53:25Z",
            actor: "flint",
            kind: "completion",
            workItem: "q-12",
            claim: "unwitnessed",
            evidence: "q-12",
            witness: EvidenceLedger.witness(),
            prevHash: EvidenceLedger.hash(of: witnessed),
            witnessed: false
        )
        let bareState = CharacterCompute.state(character: flint, rows: [], source: source, ledgerEvents: [unwitnessed], xpSources: noAliasXP)
        XCTAssertEqual(bareState.xp, 0, "a bare sub-done with no witnessed turn pays nothing")
        XCTAssertEqual(bareState.tasksCompleted, 0)
    }

    /// The ledger list distinguishes witnessed vs unwitnessed rows in plain words.
    func testLedgerListDistinguishesWitnessedVsUnwitnessed() async throws {
        let root = try self.ledgerRoot()
        let ledger = EvidenceLedger(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        _ = try ledger.recordCompletion(actor: "flint", workItem: "q-12", claim: "quest q-12 settled by flint", evidence: "quest q-12")
        let witnessedList = try await self.withEnv(["TOB_LEDGER": root]) {
            try await self.runLedgerListCapture([])
        }
        XCTAssertTrue(witnessedList.contains("seq 1 kind completion"))
        XCTAssertTrue(witnessedList.contains("witnessed"))

        _ = try ledger.recordUnwitnessed(actor: "flint", workItem: "q-12")
        let unwitnessedList = try await self.withEnv(["TOB_LEDGER": root]) {
            try await self.runLedgerListCapture([])
        }
        XCTAssertTrue(unwitnessedList.contains("seq 2 kind completion"))
        XCTAssertTrue(unwitnessedList.contains("unwitnessed"))
    }

    // MARK: - F11: a torn final line is reported, never silently walked past

    /// F11 (v0.4.0 review LOW): a torn final line — a partial row the writer
    /// never finished — is REPORTED by the verify (the chain cannot honestly
    /// hold), and the read keeps the valid prefix readable.
    func testVerifyReportsATornFinalLineInsteadOfSilentlyPassing() throws {
        let root = try self.ledgerRoot()
        let ledger = EvidenceLedger(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        _ = try ledger.append(actor: "flint", kind: "completion", claim: "flint shipped the party cast", evidence: "chough:2026-11-27-party-cast-1")
        let events = try ledger.loadEvents()
        let url = EvidenceLedger.eventsURL(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        let line1 = EvidenceLedger.line(of: events[0])
        // A torn final line: a partial row the writer never finished.
        try "\(line1)\n{\"actor\":\"flint\",\"kind\":\"usage\"".write(to: url, atomically: true, encoding: .utf8)
        XCTAssertThrowsError(try ledger.verify()) { error in
            guard let ledgerError = error as? EvidenceLedgerError, case .tornLine(let line) = ledgerError else { return XCTFail("the torn final line must fail the verify with a tornLine, got \(error)") }
            XCTAssertFalse(line.isEmpty)
        }
    }

    // MARK: - F7: a mid-file chain break keeps the valid prefix visible

    /// F7 (v0.4.0 review MEDIUM): a mid-file chain break keeps the valid prefix
    /// readable (the agent status panel reads through the preserving read, so a
    /// break renders the rows it did read, next to the honest unverified marker,
    /// instead of erasing the ledger from the panel).
    func testReadLedgerPreservingValidPrefixKeepsTheValidPrefixOnBreak() throws {
        let root = try self.ledgerRoot()
        let ledger = EvidenceLedger(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        _ = try ledger.append(actor: "flint", kind: "completion", claim: "flint shipped the party cast", evidence: "chough:2026-11-27-party-cast-1")
        let events = try ledger.loadEvents()
        let line1 = EvidenceLedger.line(of: events[0])
        let forged = """
        {"actor":"qwen38","claim":"tampered","evidence":"review:2026-11-27-party-cast-1","kind":"review_verdict","prev_hash":"deadbeef","seq":2,"ts":"2026-11-27T22:20:04Z","witness":"\(EvidenceLedger.witness())"}
        """
        try "\(line1)\n\(forged)\n".write(to: EvidenceLedger.eventsURL(env: root, home: URL(fileURLWithPath: "/tmp", isDirectory: true)), atomically: true, encoding: .utf8)
        let read = try ledger.readLedgerPreservingValidPrefix()
        XCTAssertEqual(read.events.count, 1, "the valid prefix stays readable past a mid-file break")
        XCTAssertNotNil(read.error)
        XCTAssertThrowsError(try ledger.verify()) { error in
            guard let chainBreak = error as? EvidenceLedgerError, case .chainBreak = chainBreak else { return XCTFail("the mid-file break must fail the verify with a chainBreak, got \(error)") }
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
        let url = dir.appendingPathComponent("tob.toml", isDirectory: false)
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
        return try await body()
    }

    private func runAgentStatusCapture(_ arguments: [String]) async throws -> String {
        // The driving surface is name-first (`tob agent <name> status`): the
        // seat rides the parent positional, so captures normalize onto
        // `[<seat>, status, …options]`.
        var agentArguments = arguments
        if let panelIndex = agentArguments.firstIndex(where: { $0.hasPrefix("--panel") }),
           agentArguments.index(after: panelIndex) < agentArguments.count {
            let panel = agentArguments[agentArguments.index(after: panelIndex)]
            agentArguments = [panel, "status"] + agentArguments.filter { $0 != "--panel" && $0 != panel }
        } else if let first = agentArguments.first, !first.hasPrefix("-") {
            agentArguments = [first, "status"] + Array(agentArguments[1...])
        }
        let command = try Agent.parseAsRoot(agentArguments)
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
        flushStandardOut()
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
            flushStandardOut()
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
