import Foundation
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import TobKit

/// party-cast-1 build step 5: the council fanout — `tob agent party <party>
/// "<message>"` (design docs/DESIGN-party-layer.md §9.3, the party-cast-1 design's
/// Leif decision that the council has no quest board — advisor seats in turn,
/// verdict files, collected replies plus a disagreement line, honest outcomes).

/// agent-safety-1 scope 5: the council's fake assignments carry REAL binding
/// digests so the pre-spawn binding check passes (the fake digests of the
/// earlier tests would refuse every spawn now that B5 is wired).
private func realAssignment(role: String, character: String, seatName: String, template: String, model: String, provider: String) -> PartySeatAssignment {
    let seat = SeatsSeat(name: seatName, harness: "herdr", template: template, model: model, provider: provider, role: role)
    return PartySeatAssignment(role: role, character: character, seat: seatName, bindingDigest: PartyFileStore.bindingDigest(seat: seat))
}

final class AgentPartyCouncilTests: XCTestCase {

    // MARK: - verdict key + disagreement line

    /// The normalized verdict key of one reply is the first line, trimmed,
    /// lowercased and whitespace-collapsed (the verdict keyword's carrier).
    func testVerdictKeyNormalizesTheFirstLineOfAReply() {
        let key = CouncilFanout.verdictKey(for: "PASS — confirmed HEAD 3945eeb. All fixes verified.")
        XCTAssertEqual(key, "pass — confirmed head 3945eeb. all fixes verified.")
    }

    /// The normalized verdict key lowercases and collapses whitespace.
    func testVerdictKeyCollapsesWhitespaceAndLowercases() {
        XCTAssertEqual(CouncilFanout.verdictKey(for: "  BLOCK:  the cache path fix misses the bug \n\nsecond line"), "block: the cache path fix misses the bug")
    }

    /// Two agreeing verdicts produce no disagreement line; a single speaker
    /// cannot disagree with itself.
    func testDisagreementLineIsNilWhenTheVerdictsAgree() {
        let verdicts = [
            CouncilFanout.CouncilVerdict(seat: "astra", outcome: .done, reply: "PASS — confirmed HEAD 3945eeb.", verdictKey: "pass — confirmed head 3945eeb."),
            CouncilFanout.CouncilVerdict(seat: "fable", outcome: .done, reply: "PASS — confirmed HEAD 3945eeb.", verdictKey: "pass — confirmed head 3945eeb."),
        ]
        XCTAssertNil(CouncilFanout.disagreementLine(for: verdicts))
    }

    /// Diverging verdicts produce a plain disagreement line naming both.
    func testDisagreementLineNamesDivergence() {
        let verdicts = [
            CouncilFanout.CouncilVerdict(seat: "astra", outcome: .done, reply: "PASS — confirmed HEAD 3945eeb.", verdictKey: "pass — confirmed head 3945eeb."),
            CouncilFanout.CouncilVerdict(seat: "fable", outcome: .done, reply: "BLOCK — the cache path fix misses the bug.", verdictKey: "block — the cache path fix misses the bug."),
        ]
        let line = CouncilFanout.disagreementLine(for: verdicts)
        XCTAssertNotNil(line)
        XCTAssertTrue(line!.contains("disagreement"), "the line must say so plainly: \(line!)")
        XCTAssertTrue(line!.contains("astra"), "the line must name the first speaker: \(line!)")
        XCTAssertTrue(line!.contains("fable"), "the line must name the second speaker: \(line!)")
    }

    // MARK: - the council fanout: two advisor seats, fake short-lived task

    /// Two advisor seats convened in turn through a fake harness: the round
    /// collects both replies, writes each member's verdict file from the turn
    /// output under `<sessions>/<seat>/verdict-<ts>.md`, and reports no
    /// disagreement when the verdicts agree.
    func testCouncilFanoutConvenesTwoAdvisorSeatsWritesVerdictFilesAndCollectsReplies() async throws {
        let fake = FakeCouncilHarness()
        fake.replies["tob-astra"] = "PASS — confirmed HEAD 3945eeb; all fixes verified."
        fake.replies["tob-fable"] = "PASS — confirmed HEAD 3945eeb; all fixes verified."

        let astraSeat = SeatsSeat(name: "astra", harness: "herdr", template: "qwen38-reviewer", model: "omlx/Qwen3.8-27B-oQ6e-mtp", provider: "omlx", role: "advisor")
        let fableSeat = SeatsSeat(name: "fable", harness: "herdr", template: "glm53-reviewer", model: "omlx/GLM-5.3-Flash-oQ4e-mtp", provider: "omlx", role: "advisor")
        let advisors = [
            CouncilFanout.CouncilAdvisor(
                assignment: PartySeatAssignment(role: "advisor", character: "astra", seat: "astra", bindingDigest: PartyFileStore.bindingDigest(seat: astraSeat)),
                seat: astraSeat
            ),
            CouncilFanout.CouncilAdvisor(
                assignment: PartySeatAssignment(role: "advisor", character: "fable", seat: "fable", bindingDigest: PartyFileStore.bindingDigest(seat: fableSeat)),
                seat: fableSeat
            ),
        ]

        let verdictsRoot = FileManager.default.temporaryDirectory.appendingPathComponent("tob-council-\(UUID().uuidString)", isDirectory: true)
        let round = try await CouncilFanout.runCouncil(
            harness: fake,
            advisors: advisors,
            message: "the council reviews the fix round",
            roundDeadline: Date().addingTimeInterval(60),
            verdictsRoot: verdictsRoot
        )

        XCTAssertEqual(round.verdicts.count, 2, "both advisors spoke and produced verdicts")
        XCTAssertEqual(round.timedOut, [], "no member timed out in the fake round")
        XCTAssertEqual(round.verdicts.map { $0.seat }, ["astra", "fable"], "the spokes run in party order")
        for verdict in round.verdicts {
            XCTAssertNotNil(verdict.verdictFile, "each settled member's verdict file is recorded")
            let path = verdict.verdictFile!
            XCTAssertTrue(FileManager.default.fileExists(atPath: path), "the verdict file must exist: \(path)")
            XCTAssertTrue(path.hasSuffix(".md"), "the verdict file is a .md verdict file: \(path)")
            XCTAssertTrue(path.contains("/\(verdict.seat)/verdict-"), "the verdict file lives under <sessions>/<seat>/verdict-<ts>.md: \(path)")
            let content = try String(contentsOfFile: path, encoding: .utf8)
            XCTAssertTrue(content.contains("PASS"), "the verdict file holds the turn output: \(content)")
        }
        XCTAssertNil(CouncilFanout.disagreementLine(for: round.verdicts), "agreeing verdicts must not disagree")
    }

    /// The honest timeout path: a member whose turn never settles is recorded
    /// with its honest outcome and skipped — never invented a verdict — while the
    /// member that did settle produces its verdict.
    func testCouncilFanoutTimesOutHonestlyAndSkipsTheUnsettledMember() async throws {
        let fake = FakeCouncilHarness()
        fake.replies["tob-fable"] = "BLOCK — the cache path fix misses the bug."
        fake.unobserved.insert("tob-astra")

        let astraSeat = SeatsSeat(name: "astra", harness: "herdr", template: "qwen38-reviewer", model: "omlx/Qwen3.8-27B-oQ6e-mtp", provider: "omlx", role: "advisor")
        let fableSeat = SeatsSeat(name: "fable", harness: "herdr", template: "glm53-reviewer", model: "omlx/GLM-5.3-Flash-oQ4e-mtp", provider: "omlx", role: "advisor")
        let advisors = [
            CouncilFanout.CouncilAdvisor(
                assignment: PartySeatAssignment(role: "advisor", character: "astra", seat: "astra", bindingDigest: PartyFileStore.bindingDigest(seat: astraSeat)),
                seat: astraSeat
            ),
            CouncilFanout.CouncilAdvisor(
                assignment: PartySeatAssignment(role: "advisor", character: "fable", seat: "fable", bindingDigest: PartyFileStore.bindingDigest(seat: fableSeat)),
                seat: fableSeat
            ),
        ]

        let round = try await CouncilFanout.runCouncil(
            harness: fake,
            advisors: advisors,
            message: "the council reviews the fix round",
            roundDeadline: Date().addingTimeInterval(60),
            verdictsRoot: FileManager.default.temporaryDirectory.appendingPathComponent("tob-council-\(UUID().uuidString)", isDirectory: true)
        )

        XCTAssertEqual(round.verdicts.count, 1, "the unsettled member is skipped, not invented a verdict for")
        XCTAssertEqual(round.timedOut, ["astra"], "the honest outcome names the member that did not settle")
        XCTAssertEqual(round.verdicts.first?.seat, "fable")
        XCTAssertEqual(round.verdicts.first?.verdictKey, "block — the cache path fix misses the bug.")
    }

    /// The round deadline is ONE shared budget: the send wait gets only the
    /// REMAINING round time after the launch wait consumed part of it — the
    /// pre-fix code reused the launch wait's `remaining` for both waits, so a
    /// member could spend ~2x the round budget. The fake launch turn is slow, so
    /// the send wait must get strictly less than the full round deadline.
    func testCouncilSendWaitGetsOnlyTheRemainingRoundBudget() async throws {
        let fake = FakeCouncilHarness()
        fake.launchDelays["tob-astra"] = 2
        fake.replies["tob-astra"] = "PASS — all fixes verified."
        fake.replies["tob-fable"] = "PASS — all fixes verified."

        let astraSeat = SeatsSeat(name: "astra", harness: "herdr", template: "qwen38-reviewer", model: "omlx/Qwen3.8-27B-oQ6e-mtp", provider: "omlx", role: "advisor")
        let fableSeat = SeatsSeat(name: "fable", harness: "herdr", template: "glm53-reviewer", model: "omlx/GLM-5.3-Flash-oQ4e-mtp", provider: "omlx", role: "advisor")
        let advisors = [
            CouncilFanout.CouncilAdvisor(
                assignment: PartySeatAssignment(role: "advisor", character: "astra", seat: "astra", bindingDigest: PartyFileStore.bindingDigest(seat: astraSeat)),
                seat: astraSeat
            ),
            CouncilFanout.CouncilAdvisor(
                assignment: PartySeatAssignment(role: "advisor", character: "fable", seat: "fable", bindingDigest: PartyFileStore.bindingDigest(seat: fableSeat)),
                seat: fableSeat
            ),
        ]

        let round = try await CouncilFanout.runCouncil(
            harness: fake,
            advisors: advisors,
            message: "the council reviews the fix round",
            roundDeadline: Date().addingTimeInterval(60),
            verdictsRoot: FileManager.default.temporaryDirectory.appendingPathComponent("tob-council-\(UUID().uuidString)", isDirectory: true),
            roundDeadlineSeconds: CouncilFanout.roundDeadlineSeconds(for: nil)
        )

        XCTAssertEqual(round.verdicts.count, 2, "both advisors spoke and produced verdicts")
        XCTAssertEqual(round.timedOut, [], "no member timed out in the fake round")

        // Two waits per advisor: the launch turn and the send turn of advisor 1
        // (the slow launch).
        XCTAssertEqual(fake.waitTimeouts.count, 4, "the round waits launch then send per advisor")
        guard let launchWait = fake.waitTimeouts[0], let sendWait = fake.waitTimeouts[1] else {
            return XCTFail("the round must wait on the launch handle and then the send handle")
        }
        // The launch turn took ~2s of the 60s shared round budget, so the send
        // wait must get only the remaining ~58s — strictly less than the full
        // round budget, and still positive.
        XCTAssertTrue(sendWait < launchWait - 1, "the send wait must get only the remaining round budget, not the full budget again: launch=\(launchWait) send=\(sendWait)")
        XCTAssertTrue(sendWait > 50, "the send wait keeps the round's remaining budget (~58s), got \(sendWait)")
    }

    /// Only a settled enough outcome is a verdict: a done or message outcome
    /// carries the reply; a blocked / no-turn / unobserved / error outcome is
    /// the honest "no verdict", never an invented one (the poll has no decision
    /// and no lead turn to synthesize a verdict from).
    func testVerdictSettledRefusesBlockedNoTurnUnobservedAndErrorOutcomes() {
        XCTAssertTrue(CouncilFanout.verdictSettled(.done))
        XCTAssertTrue(CouncilFanout.verdictSettled(.message("the member answered")))
        XCTAssertFalse(CouncilFanout.verdictSettled(.blocked))
        XCTAssertFalse(CouncilFanout.verdictSettled(.noTurn))
        XCTAssertFalse(CouncilFanout.verdictSettled(.unobserved))
        XCTAssertFalse(CouncilFanout.verdictSettled(.error("the turn failed")))

        // A member that did not settle is timed out honestly, not a verdict.
        XCTAssertTrue(CouncilFanout.didNotSettle(.unobserved))
        XCTAssertTrue(CouncilFanout.didNotSettle(.error("the turn failed")))
        XCTAssertFalse(CouncilFanout.didNotSettle(.done))
        XCTAssertFalse(CouncilFanout.didNotSettle(.noTurn))
    }

    /// The fake conductor-facing harness for the council round: advisor seats,
    /// fake short-lived tasks (the fake replies settle immediately), plus an
    /// opt-in set of sessions whose turn never settles (the honest timeout).
    final class FakeCouncilHarness: Harness, @unchecked Sendable {
        typealias SessionID = String
        typealias TurnHandle = HarnessTurn
        typealias Transcript = HarnessTranscript
        typealias SpawnOptions = HarnessSpawnOptions

        private(set) var nextSession = 0
        private(set) var launchOutcomes: [String: Outcome] = [:]
        private(set) var turns: [String: [Int: Outcome]] = [:]
        var replies: [String: String] = [:]
        var unobserved: Set<String> = []
        /// When set, a `send` parks here — a blocking backend wait — until it is
        /// signaled. The backend seam the round's off-the-cooperative-pool fix is
        /// proven against: a parked backend call must not consume a
        /// Swift-concurrency cooperative thread.
        var sendGate: DispatchSemaphore? = nil
        private let sendLock = NSLock()
        private var sendOnOffCooperativePoolThread = false
        /// Whether the blocking backend `send` is running on the
        /// off-cooperative-pool queue's thread — the marker the async conductor's
        /// hop set through the queue's dispatch specific when it dispatched the
        /// send there. The proof is the queue marker, not thread identity: a raw
        /// pthread_t handle cannot be compared for identity across thread
        /// lifecycle events, so the queue's dispatch specific is the marker.
        func noteSendOnOffCooperativePoolThread() { sendLock.lock(); defer { sendLock.unlock() }; sendOnOffCooperativePoolThread = AgentCommandHarness.isOffCooperativePoolThread() }
        func didSendRunOnOffCooperativePoolThread() -> Bool { sendLock.lock(); defer { sendLock.unlock() }; return sendOnOffCooperativePoolThread }
        /// The per-session launch-turn delay (seconds) before it settles — the
        /// "slow launch" the round-budget test drives.
        var launchDelays: [String: Double] = [:]
        /// The timeout each `wait` was asked for, in ask order.
        private(set) var waitTimeouts: [TimeInterval?] = []

        func spawn(name: String?, task: String, cwd: URL?, options: SpawnOptions?) throws -> (SessionID, TurnHandle) {
            nextSession += 1
            // The fake's session id IS the spawn name the conductor asked for (the
            // tob-owned `tob-<seat>`), so the fake's live set, its kills and its
            // reply keys all answer the owning-process teardown seam truthfully.
            let trimmedName = (name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let id = trimmedName.isEmpty ? "council-fake-\(nextSession)" : trimmedName
            liveSessions.insert(id)
            launchOutcomes[id] = .noTurn
            return (id, HarnessTurn(session: id, turn: nil))
        }

        func send(_ session: SessionID, text: String) throws -> TurnHandle {
            noteSendOnOffCooperativePoolThread()
            if let sendGate { sendGate.wait() }
            let turn = HarnessTurn(session: session, turn: 1)
            let outcome = unobserved.contains(session) ? Outcome.unobserved : Outcome.message(replies[session] ?? "PASS — fake council reply")
            turns[session] = [1: outcome]
            return turn
        }

        func read(_ session: SessionID) throws -> Transcript {
            HarnessTranscript(sessionID: session, status: nil, text: replies[session] ?? "", complete: true, how: "fake", why: nil)
        }

        func wait(_ turn: TurnHandle, timeout: TimeInterval?) throws -> Outcome {
            waitTimeouts.append(timeout)
            if turn.turn == nil {
                let delay = launchDelays[turn.session] ?? 0
                if delay > 0 { Thread.sleep(forTimeInterval: delay) }
                return launchOutcomes[turn.session] ?? .noTurn
            }
            if let outcome = turns[turn.session]?[turn.turn!] { return outcome }
            return .unobserved
        }

        /// The live sessions this fake backend instance spawned — the fake's live
        /// set, keyed by the spawn name (the tob-owned `tob-<seat>`): the `ls` the
        /// owning-process teardown helper's post-round assertion reads, so a
        /// teardown that kills each advisor's session leaves no live session.
        private var liveSessions: Set<String> = []
        private let liveLock = NSLock()
        /// Sessions this backend instance killed — the evidence the party
        /// command's rune-round teardown (the ONE FIX) kills through here.
        private(set) var killedSessions: [String] = []
        private let killedLock = NSLock()
        func kill(_ session: SessionID) throws {
            killedLock.lock()
            defer { killedLock.unlock() }
            killedSessions.append(session)
            liveLock.lock()
            defer { liveLock.unlock() }
            liveSessions.remove(session)
        }
        var killedList: [String] {
            killedLock.lock()
            defer { killedLock.unlock() }
            return killedSessions
        }

        /// The fake's live set: one live session per spawned spawn name, the
        /// sessions a teardown has not killed yet.
        func ls() throws -> [SessionRef] {
            liveLock.lock()
            defer { liveLock.unlock() }
            return liveSessions.sorted().map { SessionRef(address: $0, state: "live", name: $0, template: nil) }
        }
    }

    // MARK: - source 3: the poll verdict pays the reviewer only for cross-seat review

    /// SOURCE 3: a self-review — the advisor reviewing its own seat's work — is
    /// recorded with no ledger row: the poll verdict witnesses nothing that the
    /// reviewer itself delivered, so no reviewed work is carried and nothing is
    /// paid.
    func testSelfReviewRecordsNoLedgerRow() async throws {
        let fake = FakeCouncilHarness()
        fake.replies["tob-astra"] = "PASS — all fixes verified."

        let astraSeat = SeatsSeat(name: "astra", harness: "herdr", template: "qwen38-reviewer", model: "omlx/Qwen3.8-27B-oQ6e-mtp", provider: "omlx", role: "advisor")
        let advisors = [
            CouncilFanout.CouncilAdvisor(
                assignment: PartySeatAssignment(role: "advisor", character: "astra", seat: "astra", bindingDigest: PartyFileStore.bindingDigest(seat: astraSeat)),
                seat: astraSeat
            ),
        ]

        let ledgerRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-council-ledger-self-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: ledgerRoot, withIntermediateDirectories: true)
        setenv("TOB_LEDGER", ledgerRoot.path, 1)
        defer { setenv("TOB_LEDGER", "", 1) }

        let round = try await CouncilFanout.runCouncil(
            harness: fake,
            advisors: advisors,
            message: "the council reviews the fix round",
            roundDeadline: Date().addingTimeInterval(60),
            verdictsRoot: FileManager.default.temporaryDirectory.appendingPathComponent("tob-council-self-\(UUID().uuidString)", isDirectory: true),
            reviewedWork: CouncilFanout.CouncilReviewedWork(seat: "astra", artifact: "quest:q-12")
        )

        XCTAssertEqual(round.verdicts.count, 1)
        XCTAssertNil(round.verdicts.first?.reviewedSeat, "a self-review carries no reviewed work")
        XCTAssertNil(round.verdicts.first?.reviewedWorkItem)
        XCTAssertTrue(round.ledgerErrors.isEmpty, "a self-review writes nothing: \(round.ledgerErrors)")
        let ledger = EvidenceLedger(env: ledgerRoot.path, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        XCTAssertEqual(try ledger.loadEvents().count, 0, "a self-review records nothing")
    }

    /// SOURCE 3: a cross-seat review — the advisor reviewing a DIFFERENT seat's
    /// work — records one review_verdict row for the reviewer, keyed
    /// `review:<reviewed-seat>:<artifact>`, and the poll verdict is the witnessed
    /// turn that pays it.
    func testCrossSeatReviewVerdictRecordsTheReviewerLedgerRow() async throws {
        let fake = FakeCouncilHarness()
        fake.replies["tob-astra"] = "PASS — all fixes verified."

        let astraSeat = SeatsSeat(name: "astra", harness: "herdr", template: "qwen38-reviewer", model: "omlx/Qwen3.8-27B-oQ6e-mtp", provider: "omlx", role: "advisor")
        let advisors = [
            CouncilFanout.CouncilAdvisor(
                assignment: PartySeatAssignment(role: "advisor", character: "astra", seat: "astra", bindingDigest: PartyFileStore.bindingDigest(seat: astraSeat)),
                seat: astraSeat
            ),
        ]

        let ledgerRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-council-ledger-cross-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: ledgerRoot, withIntermediateDirectories: true)
        setenv("TOB_LEDGER", ledgerRoot.path, 1)
        defer { setenv("TOB_LEDGER", "", 1) }

        let round = try await CouncilFanout.runCouncil(
            harness: fake,
            advisors: advisors,
            message: "the council reviews the fix round",
            roundDeadline: Date().addingTimeInterval(60),
            verdictsRoot: FileManager.default.temporaryDirectory.appendingPathComponent("tob-council-cross-\(UUID().uuidString)", isDirectory: true),
            reviewedWork: CouncilFanout.CouncilReviewedWork(seat: "fable", artifact: "quest:q-12")
        )

        XCTAssertEqual(round.verdicts.count, 1)
        XCTAssertEqual(round.verdicts.first?.reviewedSeat, "fable")
        XCTAssertEqual(round.verdicts.first?.reviewedWorkItem, "review:fable:quest:q-12")
        XCTAssertTrue(round.ledgerErrors.isEmpty, "the cross-seat review must record through the ledger: \(round.ledgerErrors)")
        let ledger = EvidenceLedger(env: ledgerRoot.path, home: URL(fileURLWithPath: "/tmp", isDirectory: true))
        let events = try ledger.loadEvents()
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events[0].actor, "astra")
        XCTAssertEqual(events[0].kind, "review_verdict")
        XCTAssertEqual(events[0].workItem, "review:fable:quest:q-12")
        XCTAssertEqual(events[0].evidence, "review:fable:quest:q-12")
        let awards = EvidenceAwards.awards(forEvents: events)
        XCTAssertEqual(awards.count, 1)
        XCTAssertEqual(awards[0].beneficiary, "astra")
        XCTAssertEqual(awards[0].kind, "review_verdict")
        XCTAssertEqual(awards[0].workItem, "review:fable:quest:q-12")
        XCTAssertEqual(awards[0].value, EvidenceLedger.reviewVerdictAward)
    }

    // MARK: - the council harness follows the seat bindings (the rune-leg ONE FIX)

    /// The ONE FIX, end to end at the harness seam: an ALL-RUNE advisor party
    /// resolves the council backend through the rune backend — every advisor
    /// seat's backend kind is `rune` — and the round convenes through the one
    /// RuneHarness that serves it. The round is proven with a FAKE agent the
    /// fake template names plus a real PTY child (like the template-runtime
    /// test), not a mock harness: the launch execs the template's runtime argv
    /// with no task prose in a shell, and the send genuinely settles through
    /// the ported send-and-settle rules.
    func testAllRuneCouncilRoundConvenesThroughTheRuneBackend() async throws {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-council-rune-\(UUID().uuidString)", isDirectory: true)
        let templatesHome = home.appendingPathComponent(".config/herdr-core/templates", isDirectory: true)
        try FileManager.default.createDirectory(at: templatesHome, withIntermediateDirectories: true)
        let agentBin = home.appendingPathComponent("fake-agent-bin", isDirectory: true)
        try FileManager.default.createDirectory(at: agentBin, withIntermediateDirectories: true)
        let agentPath = agentBin.appendingPathComponent("fake-agent", isDirectory: false)
        let script = """
        #!/bin/sh
        echo "FAKE-AGENT-READY"
        read -r line
        echo "FAKE-GOT:$line"
        read -r line
        echo "FAKE-GOT:$line"
        read -r line
        echo "FAKE-GOT:$line"
        """
        try script.write(to: agentPath, atomically: true, encoding: .utf8)
        let chmod = Process()
        chmod.executableURL = URL(fileURLWithPath: "/bin/chmod")
        chmod.arguments = ["0755", agentPath.path]
        try chmod.run()
        chmod.waitUntilExit()
        defer { try? FileManager.default.removeItem(at: home) }

        let templatePath = templatesHome.appendingPathComponent("fake-agent.md", isDirectory: false)
        try """
        ---
        name: fake-agent
        description: the fake agent
        command: \(agentPath.path)
        ---
        You are a fake agent.
        """.write(to: templatePath, atomically: true, encoding: .utf8)

        let runeSeat = SeatsSeat(name: "astra", harness: "rune", template: "fake-agent", model: "omlx/Qwen3.8-27B-oQ6e-m-t", provider: "omlx", role: "advisor")
        let advisors = [
            CouncilFanout.CouncilAdvisor(
                assignment: PartySeatAssignment(role: "advisor", character: "astra", seat: "astra", bindingDigest: PartyFileStore.bindingDigest(seat: runeSeat)),
                seat: runeSeat
            ),
        ]

        let backend = try AgentCommandHarness.councilBackendKind(for: advisors, environment: ProcessInfo.processInfo.environment)
        XCTAssertEqual(backend, "rune", "an all-rune advisor party resolves the rune backend")

        let harness = try AgentCommandHarness.makeRuneBackendHarness(for: runeSeat, templatesHome: templatesHome)
        XCTAssertTrue(harness is RuneHarness, "the all-rune advisor party convenes through the rune backend, not the Herdr backend")

        let round = try await CouncilFanout.runCouncil(
            harness: harness,
            advisors: advisors,
            message: "the council reviews the fix round",
            roundDeadline: Date().addingTimeInterval(60),
            verdictsRoot: FileManager.default.temporaryDirectory.appendingPathComponent("tob-council-rune-\(UUID().uuidString)", isDirectory: true)
        )

        XCTAssertEqual(round.verdicts.count, 1, "the all-rune round produced the advisor's verdict through the real PTY")
        XCTAssertEqual(round.timedOut, [], "the real-PTY round settled, so no member timed out honestly")
        try? harness.kill("tob-\(runeSeat.name)")
    }

    /// The round must run its harness backend calls off the Swift-concurrency
    /// cooperative pool: the rune's backend send-and-settle is a blocking poll
    /// loop, so the async conductor must not run it on a cooperative thread — the
    /// pre-fix conductor awaited the blocking send on the cooperative thread
    /// itself, which is what wedged the CI runner's xctest process mid-suite. The
    /// proof is the off-cooperative-pool queue's dispatch-specific marker (a raw
    /// pthread_t handle is not comparable for thread identity across thread
    /// lifecycle events), and the test fails without the hop because the blocking
    /// send would then run on the round task's own thread, off the marker.
    func testCouncilRoundRunsItsHarnessBlockingOffTheCooperativePool() async throws {
        let fake = FakeCouncilHarness()
        fake.replies["tob-astra"] = "PASS — all fixes verified."
        fake.sendGate = DispatchSemaphore(value: 0)

        let astraSeat = SeatsSeat(name: "astra", harness: "herdr", template: "qwen38-reviewer", model: "omlx/Qwen3.8-27B-oQ6e-m-t", provider: "omlx", role: "advisor")
        let advisors = [
            CouncilFanout.CouncilAdvisor(
                assignment: PartySeatAssignment(role: "advisor", character: "astra", seat: "astra", bindingDigest: PartyFileStore.bindingDigest(seat: astraSeat)),
                seat: astraSeat
            ),
        ]

        let roundTask: Task<CouncilFanout.CouncilRoundOutcome, Error> = Task {
            return try await CouncilFanout.runCouncil(
                harness: fake,
                advisors: advisors,
                message: "the council reviews the fix round",
                roundDeadline: Date().addingTimeInterval(60),
                verdictsRoot: FileManager.default.temporaryDirectory.appendingPathComponent("tob-council-pool-\(UUID().uuidString)", isDirectory: true)
            )
        }

        // Park the round on the blocking fake send, then confirm the park landed
        // on the off-cooperative-pool queue's thread: a blocking backend call must
        // not run on — and park — a Swift-concurrency cooperative thread. The fake
        // records the queue's dispatch-specific marker the conductor set when it
        // hopped the send; without the hop the send would run on the round task's
        // own thread, off the marker, and this assertion fails.
        try await Task.sleep(nanoseconds: 300_000_000)
        let parkedOnOffCooperativePool = fake.didSendRunOnOffCooperativePoolThread()
        XCTAssertTrue(parkedOnOffCooperativePool, "the round's blocking backend send must run off the cooperative pool: it must run on the off-cooperative-pool queue's thread, not on a Swift-concurrency cooperative thread")
        fake.sendGate?.signal()
        let round = try await roundTask.value
        XCTAssertEqual(round.verdicts.count, 1, "the round still convened its advisor verdict after the park was released")
    }

    /// A MIXED advisor party — one seat on the rune backend, one on the Herdr
    /// backend — refuses honestly, naming the seats and their backends, before
    /// any council round ran.
    func testMixedCouncilRefusesNamingTheSeatsAndTheirBackends() throws {
        let runeAdvisor = CouncilFanout.CouncilAdvisor(
            assignment: PartySeatAssignment(role: "advisor", character: "astra", seat: "astra", bindingDigest: PartyFileStore.bindingDigest(seat: SeatsSeat(name: "astra", harness: "rune", template: "qwen38-reviewer", model: "omlx/Qwen3.8-27B-oQ6e-m-t", provider: "omlx", role: "advisor"))),
            seat: SeatsSeat(name: "astra", harness: "rune", template: "qwen38-reviewer", model: "omlx/Qwen3.8-27B-oQ6e-m-t", provider: "omlx", role: "advisor")
        )
        let herdrAdvisor = CouncilFanout.CouncilAdvisor(
            assignment: PartySeatAssignment(role: "advisor", character: "fable", seat: "fable", bindingDigest: PartyFileStore.bindingDigest(seat: SeatsSeat(name: "fable", harness: "herdr", template: "glm53-reviewer", model: "omlx/GLM-5.3-Flash-oQ4e-m-t", provider: "omlx", role: "advisor"))),
            seat: SeatsSeat(name: "fable", harness: "herdr", template: "glm53-reviewer", model: "omlx/GLM-5.3-Flash-oQ4e-m-t", provider: "omlx", role: "advisor")
        )
        let advisors = [runeAdvisor, herdrAdvisor]
        var env = ProcessInfo.processInfo.environment
        env["TOB_HC"] = "/bin/sh"
        XCTAssertThrowsError(try AgentCommandHarness.councilBackendKind(for: advisors, environment: env)) { error in
            guard let drivingError = error as? AgentDrivingError else { return XCTFail("the mixed council must refuse with the harness error, got \(error)") }
            guard case .mixedCouncilBackend(let seats, let backends) = drivingError else { return XCTFail("the mixed council must refuse with the mixedCouncilBackend error, got \(drivingError)") }
            XCTAssertEqual(seats, ["astra", "fable"], "the refusal must name the seats")
            XCTAssertEqual(backends, ["rune", "herdr"], "the refusal must name each seat's backend")
            XCTAssertTrue("\(error)".contains("mixed council"), "the refusal must say so plainly: \(error)")
        }
    }

    /// The ALL-HERDR council keeps the Herdr backend: every advisor seat
    /// resolves to Herdr when the Herdr install is present — the party the
    /// pre-fix code convened through unconditionally, which must not change.
    func testAllHerdrCouncilResolvesTheHerdrBackend() throws {
        let advisors = [
            CouncilFanout.CouncilAdvisor(
                assignment: PartySeatAssignment(role: "advisor", character: "fable", seat: "fable", bindingDigest: PartyFileStore.bindingDigest(seat: SeatsSeat(name: "fable", harness: "herdr", template: "glm53-reviewer", model: "omlx/GLM-5.3-Flash-oQ4e-m-t", provider: "omlx", role: "advisor"))),
                seat: SeatsSeat(name: "fable", harness: "herdr", template: "glm53-reviewer", model: "omlx/GLM-5.3-Flash-oQ4e-m-t", provider: "omlx", role: "advisor")
            ),
        ]
        var env = ProcessInfo.processInfo.environment
        env["TOB_HC"] = "/bin/sh"
        XCTAssertEqual(try AgentCommandHarness.councilBackendKind(for: advisors, environment: env), "herdr", "an all-herdr party resolves the Herdr backend when the Herdr install is present")
    }

    // MARK: - ci-freeze-diagnostic — the party command's rune-round teardown

    /// ONE FIX (ci-freeze-diagnostic): after a council round through the
    /// process-local rune backend, the owning process tears the round's sessions
    /// down — the round runs through the owning-process teardown helper, which
    /// wraps the round with a defer that kills each advisor's spawn-name session
    /// (best effort, honest, never masking the round's result; the defer covers
    /// the round's return AND its throw), so the round ends with the session
    /// killed and the harness's live set empty.
    func testPartyRuneRoundTeardownKillsEachAdvisorSessionAndLeavesNoLiveSession() async throws {
        let fake = FakeCouncilHarness()
        fake.replies["tob-astra"] = "PASS — all fixes verified."
        fake.replies["tob-fable"] = "PASS — all fixes verified."

        let astraSeat = SeatsSeat(name: "astra", harness: "rune", template: "qwen38-reviewer", model: "omlx/Qwen3.8-27B-oQ6e-m-t", provider: "omlx", role: "advisor")
        let fableSeat = SeatsSeat(name: "fable", harness: "rune", template: "glm53-reviewer", model: "omlx/GLM-5.3-Flash-oQ4e-m-t", provider: "omlx", role: "advisor")
        let advisors = [
            CouncilFanout.CouncilAdvisor(
                assignment: PartySeatAssignment(role: "advisor", character: "astra", seat: "astra", bindingDigest: PartyFileStore.bindingDigest(seat: astraSeat)),
                seat: astraSeat
            ),
            CouncilFanout.CouncilAdvisor(
                assignment: PartySeatAssignment(role: "advisor", character: "fable", seat: "fable", bindingDigest: PartyFileStore.bindingDigest(seat: fableSeat)),
                seat: fableSeat
            ),
        ]

        // THE SAME HELPER the party command's rune branch calls: the round runs
        // through the owning-process teardown, which wraps the round with a defer
        // that kills each advisor's spawn-name session once the round is done.
        let round = try await AgentCommandHarness.runRuneCouncilOwningTeardown(harness: fake, advisors: advisors) {
            try await CouncilFanout.runCouncil(
                harness: fake,
                advisors: advisors,
                message: "the council reviews the fix round",
                roundDeadline: Date().addingTimeInterval(60),
                verdictsRoot: FileManager.default.temporaryDirectory.appendingPathComponent("tob-council-teardown-\(UUID().uuidString)", isDirectory: true)
            )
        }
        XCTAssertEqual(round.verdicts.count, 2, "the round concluded before the teardown")

        let killed = fake.killedList
        XCTAssertEqual(killed, ["tob-astra", "tob-fable"], "the rune round's teardown kills each advisor's session through the round's harness")
        XCTAssertTrue(try fake.ls().isEmpty, "the round's teardown leaves no live session behind")
    }

    /// ONE FIX (ci-freeze-diagnostic), the defer covers the round's THROW path: a
    /// round that fails still reaps the sessions it spawned — the kill runs
    /// before the error surfaces, and the error still propagates (never masked).
    func testRuneCouncilOwningTeardownKillsEvenWhenTheRoundThrows() async throws {
        let fake = FakeCouncilHarness()
        let astraSeat = SeatsSeat(name: "astra", harness: "rune", template: "qwen38-reviewer", model: "omlx/Qwen3.8-27B-oQ6e-m-t", provider: "omlx", role: "advisor")
        let advisors = [
            CouncilFanout.CouncilAdvisor(
                assignment: PartySeatAssignment(role: "advisor", character: "astra", seat: "astra", bindingDigest: PartyFileStore.bindingDigest(seat: astraSeat)),
                seat: astraSeat
            ),
        ]

        struct CouncilRoundRefusal: Error {}

        do {
            _ = try await AgentCommandHarness.runRuneCouncilOwningTeardown(harness: fake, advisors: advisors) { () async throws -> CouncilFanout.CouncilRoundOutcome in
                throw CouncilRoundRefusal()
            }
            XCTFail("the round must throw so the teardown's throw path is proven")
        } catch {
            // The teardown's defer reaped the advisor session before the error
            // surfaced; the error itself still propagates (never masked).
        }

        let killed = fake.killedList
        XCTAssertEqual(killed, ["tob-astra"], "the teardown kills even when the round throws")
        XCTAssertTrue(try fake.ls().isEmpty, "the teardown leaves no live session behind when the round throws")
    }

    /// ONE FIX (ci-freeze-diagnostic) companion — the herdr leg keeps today: a
    /// HERDR council round performs no teardown of its own (the herdr terminals
    /// persist and the suite's stop step owns them); the owning-process teardown
    /// is wired only into the command's rune branch, never into the round.
    func testHerdrCouncilRoundPerformsNoTeardown() async throws {
        let fake = FakeCouncilHarness()
        fake.replies["tob-fable"] = "PASS — all fixes verified."

        let fableSeat = SeatsSeat(name: "fable", harness: "herdr", template: "glm53-reviewer", model: "omlx/GLM-5.3-Flash-oQ4e-m-t", provider: "omlx", role: "advisor")
        let advisors = [
            CouncilFanout.CouncilAdvisor(
                assignment: PartySeatAssignment(role: "advisor", character: "fable", seat: "fable", bindingDigest: PartyFileStore.bindingDigest(seat: fableSeat)),
                seat: fableSeat
            ),
        ]

        let round = try await CouncilFanout.runCouncil(
            harness: fake,
            advisors: advisors,
            message: "the council reviews the fix round",
            roundDeadline: Date().addingTimeInterval(60),
            verdictsRoot: FileManager.default.temporaryDirectory.appendingPathComponent("tob-council-herdr-teardown-\(UUID().uuidString)", isDirectory: true)
        )
        XCTAssertEqual(round.verdicts.count, 1, "the herdr round concluded before the teardown")
        XCTAssertTrue(fake.killedList.isEmpty, "the herdr leg keeps today: the round performs no teardown — the herdr terminals persist and the suite's stop step owns them")
    }
}
