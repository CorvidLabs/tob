import Foundation

/**
 The advisor poll behind `tob agent party <party> "<message>"` — the party
 layer's advisor poll (party-cast-1 build step 5; design docs/DESIGN-party-layer.md
 §9.3, and the party-cast-1 design's Leif decision that the poll has no quest board,
 no lead turn and no decision).

 The round: per advisor, in party order, spawn-if-needed through the conductor
 facing `Harness` trait, consume the launch handle, one send of the convening
 message, wait on the send handle against the round's ONE shared conductor
 deadline (default 600s, `--deadline` override). A member that has not produced
 its turn by the deadline — or for which the deadline is already spent — is
 recorded with its honest outcome and skipped, never invented a verdict. A
 settled member's verdict file is written under the sessions root
 (`<sessions>/<seat>/verdict-<ts>.md`, the turn output) and every reply is
 collected; a disagreement line prints when the verdicts differ. The round is
 written as a quest log entry through the existing quest log mechanism.
 */

public enum CouncilFanout {
    /// The shared conductor round deadline when `--deadline` is not passed.
    public static let defaultCouncilRoundDeadlineSeconds: Double = 600

    /// The per-advisor council memory store (REQ-core-45): one file per seat
    /// at `<store>/<seat>/memory.md`. The convening prompt loads it (so round
    /// N sees round N-1's verdicts); a settled verdict appends to it, capped
    /// at the last `memoryCap` entries with an honest rollup line. Memory is
    /// presentation and continuity — never the XP source of truth; the
    /// witness chain stays that.
    public struct CouncilMemory {
        public static let memoryCap = 10
        public let root: URL

        public init(root: URL) {
            self.root = root
        }

        public func file(for seat: String) -> URL {
            root.appendingPathComponent(seat, isDirectory: true)
                .appendingPathComponent("memory.md", isDirectory: false)
        }

        /// The memory text for the convening prompt: nil when the advisor has
        /// no memory yet (first round) — the prompt simply omits the block.
        public func load(for seat: String) -> String? {
            guard let text = try? String(contentsOf: file(for: seat), encoding: .utf8),
                  !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            return text
        }

        /// Append one settled verdict to the seat's memory, capped: when the
        /// entry count would exceed the cap, the oldest entries roll up into
        /// ONE honest summary line (never an accumulating pile of rollups —
        /// the whole file is rewritten from the kept set each time).
        public func append(seat: String, verdict: String, date: Date = Date()) throws {
            let url = file(for: seat)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let formatter = ISO8601DateFormatter()
            let newEntry = "\n## round \(formatter.string(from: date))\n\(verdict.trimmingCharacters(in: .whitespacesAndNewlines))\n"
            // The round entries only: everything after the rollup header (if
            // one exists) split on the round marker.
            let existing = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
            // Round entries only: the rollup header (when present) sits at
            // the TOP of the file followed by the kept rounds; parse the
            // rounds back out of the whole file body.
            var previouslyHidden = 0
            var bodyOnly = existing
            if let range = existing.range(of: "\n## earlier rounds\n") {
                // The rollup line carries the accumulated hidden count.
                if let countRange = existing.range(of: "… (\\d+) earlier", options: .regularExpression, range: range.lowerBound..<existing.endIndex) {
                    let digits = existing[countRange].components(separatedBy: " ").filter { $0.allSatisfy(\.isNumber) }.first ?? "0"
                    previouslyHidden = Int(digits) ?? 0
                }
                bodyOnly = String(existing[range.upperBound...])
            }
            let parts = bodyOnly.components(separatedBy: "\n## round ")
            var kept = parts.dropFirst().map { "\n## round \($0)" }
            kept.append(newEntry)
            var body = ""
            if kept.count > Self.memoryCap {
                let dropped = kept.count - Self.memoryCap
                previouslyHidden += dropped
                kept = Array(kept.suffix(Self.memoryCap))
                body += "\n## earlier rounds\n… \(previouslyHidden) earlier round\(previouslyHidden == 1 ? "" : "s") not shown here; the full verdicts live in the sessions archive.\n"
            }
            for entry in kept { body += entry }
            try body.write(to: url, atomically: true, encoding: .utf8)
        }
    }

    /// The round deadline in seconds: the `--deadline` override or the default.
    public static func roundDeadlineSeconds(for override: Double?) -> Double {
        override ?? defaultCouncilRoundDeadlineSeconds
    }

    /// One advisor seat in a council round: the party seat assignment plus the
    /// configured seat that runs it.
    public struct CouncilAdvisor: Sendable {
        public let assignment: PartySeatAssignment
        public let seat: SeatsSeat

        public init(assignment: PartySeatAssignment, seat: SeatsSeat) {
            self.assignment = assignment
            self.seat = seat
        }

        public var seatName: String { assignment.seat }
    }

    /// One spoke member's verdict in a council round: the seat, the settled
    /// outcome, the turn output (the reply) and the normalized verdict key.
    /// SOURCE 3: the verdict also carries the reviewed work it witnessed (the
    /// reviewed seat and the turn-to-work mapping); both are nil for a
    /// self-review or a round that convened no reviewed work.
    public struct CouncilVerdict: Sendable {
        public let seat: String
        public let outcome: Outcome
        public let reply: String
        public let verdictKey: String
        public let verdictFile: String?

        public init(seat: String, outcome: Outcome, reply: String, verdictKey: String, verdictFile: String? = nil) {
            self.seat = seat
            self.outcome = outcome
            self.reply = reply
            self.verdictKey = verdictKey
            self.verdictFile = verdictFile
            self.reviewedSeat = nil
            self.reviewedWorkItem = nil
        }

        /// The reviewed seat the verdict witnessed; nil for a self-review or a
        /// round with no reviewed work.
        public let reviewedSeat: String?
        /// The ledger work item of the witnessed review — `review:<reviewed-seat>:<artifact>` —
        /// nil for a self-review or a round that named no work.
        public let reviewedWorkItem: String?

        public init(seat: String, outcome: Outcome, reply: String, verdictKey: String, verdictFile: String? = nil, reviewedSeat: String? = nil, reviewedWorkItem: String? = nil) {
            self.seat = seat
            self.outcome = outcome
            self.reply = reply
            self.verdictKey = verdictKey
            self.verdictFile = verdictFile
            self.reviewedSeat = reviewedSeat
            self.reviewedWorkItem = reviewedWorkItem
        }
    }

    /// The reviewed work one council round convenes about (source 3): the seat
    /// that delivered the work under review and the artifact it delivered.
    public struct CouncilReviewedWork: Sendable {
        public let seat: String
        public let artifact: String

        public init(seat: String, artifact: String) {
            self.seat = seat
            self.artifact = artifact
        }

        /// The ledger work item for one verdict witnessing this reviewed work:
        /// `review:<reviewed-seat>:<artifact>`.
        public var workItem: String { "review:\(seat):\(artifact)" }
    }

    /// The outcome of one council round: the spokes that produced verdicts, the
    /// seats that timed out honestly, and the seats whose turn errored. The
    /// ledger writes a round made (source 3) ride along as `ledgerErrors` when
    /// the tob-only writer refused one.
    public struct CouncilRoundOutcome: Sendable {
        public let verdicts: [CouncilVerdict]
        public let timedOut: [String]
        public let errors: [String]
        /// The reason per errored seat, in the same order as `errors`.
        public let errorReasons: [String]
        /// The honest ledger-write failures of the round (source 3), in the
        /// order the spokes produced verdicts.
        public let ledgerErrors: [String]

        public init(verdicts: [CouncilVerdict], timedOut: [String], errors: [String] = [], errorReasons: [String] = [], ledgerErrors: [String] = []) {
            self.verdicts = verdicts
            self.timedOut = timedOut
            self.errors = errors
            self.errorReasons = errorReasons
            self.ledgerErrors = ledgerErrors
        }
    }

    /// The advisor-role seats of a pinned party file, resolved onto the
    /// configured seats (party-cast-1 design: the party file binds roles to
    /// seats; the council convenes the advisor-role seats in turn).
    public static func advisors(in file: PartyFile, seats: [SeatsSeat]) -> [CouncilAdvisor] {
        file.seats.compactMap { assignment -> CouncilAdvisor? in
            guard assignment.role == "advisor" else { return nil }
            guard let seat = seats.first(where: { $0.name == assignment.seat || $0.name == assignment.character }) else { return nil }
            return CouncilAdvisor(assignment: assignment, seat: seat)
        }
    }

    /// The normalized verdict key of one council reply: the first line, trimmed,
    /// lowercased and whitespace-collapsed — the verdict keyword's carrier
    /// (design docs/DESIGN-party-layer.md §9.3: compare normalized verdict
    /// files' first line / verdict keyword, pass vs block, plainly).
    public static func verdictKey(for reply: String) -> String {
        let firstLine = reply.components(separatedBy: .newlines).first ?? reply
        let trimmed = firstLine.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let words = trimmed.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        return words.joined(separator: " ")
    }

    /// The disagreement line when the round's verdicts differ, nil when they
    /// agree or there is a single speaker.
    public static func disagreementLine(for verdicts: [CouncilVerdict]) -> String? {
        guard verdicts.count > 1 else { return nil }
        var distinct: [String] = []
        for verdict in verdicts {
            if !distinct.contains(verdict.verdictKey) { distinct.append(verdict.verdictKey) }
        }
        guard distinct.count > 1 else { return nil }
        let spoken = verdicts.map { "\($0.seat)=\($0.verdictKey)" }.joined(separator: "; ")
        return "disagreement: council verdicts differ — \(spoken)"
    }

    /// The quest-log note for one council round (the deliberation the quest
    /// records' log operation appends to a quest's handoff note).
    public static func roundNote(party: String, message: String, verdicts: [CouncilVerdict], timedOut: [String]) -> String {
        var spoke = verdicts.map { "\($0.seat)=\($0.verdictKey)" }
        if !timedOut.isEmpty { spoke.append("timed-out=\(timedOut.joined(separator: ", "))") }
        return "COUNCIL party \(party) round: message: \(message); verdicts: \(spoke.joined(separator: "; "))"
    }

    /// The verdict file name for one round: `verdict-<ts>.md` under
    /// `<sessions>/<seat>/`.
    public static func verdictFileName(for date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return "verdict-\(formatter.string(from: date)).md"
    }

    /// The reply to the convening turn behind a settled transcript: the text the
    /// round's send drew as the answer, read off the backend's transcript view.
    /// The verdict is the first line of THIS reply — never the first line of an
    /// earlier conversation in the same session (the round may convene a seat
    /// that already spoke). A transcript that cannot honestly identify the
    /// settled reply (not complete) reports no reply, so no verdict is invented.
    public static func reply(for transcript: HarnessTranscript) -> String {
        guard transcript.complete else { return "" }
        return transcript.text
    }

    /// Whether a settled outcome left the member's turn unsettled (timed out /
    /// failed): the honest answer, never an invented verdict.
    public static func didNotSettle(_ outcome: Outcome) -> Bool {
        switch outcome {
        case .unobserved:
            return true
        case .done:
            return false
        case .blocked:
            return false
        case .message:
            return false
        case .noTurn:
            return false
        case .error:
            return true
        }
    }

    /// The ledger work item for one witnessed review verdict (source 3): the
    /// reviewed turn's work, as `review:<reviewed-seat>:<artifact>`.
    public static func reviewWorkItem(reviewedSeat: String, artifact: String) -> String {
        return "review:\(reviewedSeat):\(artifact)"
    }

    /// Whether the advisor reviewed its own seat's work (source 3): a
    /// self-review earns nothing and records no verdict row.
    public static func isSelfReview(reviewerSeat: String, reviewedSeat: String) -> Bool {
        return reviewerSeat == reviewedSeat
    }

    /// Whether a settled outcome left the member's turn settled enough to be
    /// a verdict: a done or message outcome carries the reply; a blocked or
    /// no-turn outcome is not a verdict (the advisor poll has no decision and
    /// no lead turn to synthesize one).
    public static func verdictSettled(_ outcome: Outcome) -> Bool {
        switch outcome {
        case .done, .message:
            return true
        case .blocked, .noTurn, .unobserved, .error:
            return false
        }
    }

    /// Run one advisor poll round: for each advisor in order, spawn-if-needed →
    /// consume the launch handle → one send of the convening message → wait on
    /// the send handle against the round's ONE shared conductor deadline (default
    /// 600s, `--deadline` override); write each settled member's verdict file from
    /// the turn output; collect the replies. The round deadline is ONE shared
    /// budget: every wait gets the REMAINING time of the round, recomputed before
    /// each wait (the launch wait consumes part of it before the send wait). An
    /// advisor poll has no decision and no lead turn: a round that produces no
    /// verdict is a failed round, not a synthesis.
    @discardableResult
    public static func runCouncil<HarnessType: Harness>(
        harness: HarnessType,
        advisors: [CouncilAdvisor],
        message: String,
        roundDeadline: Date,
        verdictsRoot: URL,
        roundDeadlineSeconds: Double = CouncilFanout.defaultCouncilRoundDeadlineSeconds,
        reviewedWork: CouncilReviewedWork? = nil,
        memory: CouncilFanout.CouncilMemory? = nil
    ) async throws -> CouncilRoundOutcome where HarnessType.SpawnOptions == HarnessSpawnOptions, HarnessType.Transcript == HarnessTranscript, HarnessType.SessionID == String {
        var verdicts: [CouncilVerdict] = []
        var timedOut: [String] = []
        var errors: [String] = []
        var errorReasons: [String] = []
        var ledgerErrors: [String] = []
        for advisor in advisors {
            let seat = advisor.seatName
            // The shared round deadline is recomputed before every wait and
            // before any spawn: a spent deadline records the seat timed out and
            // continues — no launch is started for a round that can no longer
            // settle the member's turn.
            let remainingBeforeLaunch = max(0, roundDeadline.timeIntervalSinceNow)
            if remainingBeforeLaunch <= 0 {
                timedOut.append(seat)
                continue
            }
            do {
                try PartyFileStore.validateBinding(seat: advisor.seat, castDigest: advisor.assignment.bindingDigest)
                // Spawn only when the advisor has no live session (agent-safety-1
                // scope 4 semantics, shared through AgentCommandHarness); the
                // convening message is NOT the launch task — it goes out exactly
                // once via the send below.
                let sessionID: HarnessType.SessionID
                let launchHandle: HarnessType.TurnHandle?
                if let live = try await AgentCommandHarness.offCooperativePool({ try liveSessions(for: advisor.seat, harness: harness).first }) {
                    sessionID = live
                    launchHandle = nil
                } else {
                    guard let template = advisor.seat.template, !template.isEmpty else {
                        errors.append(seat)
                        continue
                    }
                    let spawnOutcome = try await AgentCommandHarness.offCooperativePool {
                        try harness.spawn(name: AgentCommandHarness.spawnName(for: advisor.seat), task: "launched by tob agent party for seat \(seat)", cwd: URL(fileURLWithPath: FileManager.default.currentDirectoryPath), options: HarnessType.SpawnOptions(background: true, template: advisor.seat.template, sessionTag: AgentCommandHarness.spawnName(for: advisor.seat)))
                    }
                    let id = spawnOutcome.0
                    let handle = spawnOutcome.1
                    sessionID = id
                    launchHandle = handle
                }
                let launchOutcome: Outcome
                if let launchHandle {
                    launchOutcome = remainingBeforeLaunch > 0
                        ? try await AgentCommandHarness.offCooperativePool { try harness.wait(launchHandle, timeout: remainingBeforeLaunch) }
                        : .error("the shared council round deadline of \(roundDeadlineSeconds) seconds elapsed before this member's launch turn settled")
                } else {
                    launchOutcome = .done
                }
                if CouncilFanout.didNotSettle(launchOutcome) {
                    timedOut.append(seat)
                    continue
                }
                // REQ-core-45: the advisor's council memory rides in the
                // convening message so round N sees round N-1's verdicts; a
                // first round (no memory) convenes with the bare message.
                let convenedMessage: String
                if let memory, let remembered = memory.load(for: seat) {
                    convenedMessage = "Your council memory from prior rounds (for continuity; the ledger and verdict archive stay the source of truth):\n\n" + remembered + "\n\n---\n\n" + message
                } else {
                    convenedMessage = message
                }
                let sendHandle = try await AgentCommandHarness.offCooperativePool { try harness.send(sessionID, text: convenedMessage) }
                // The send wait gets only the REMAINING round budget — the launch wait
                // already consumed part of it; never the whole round budget again.
                let remainingBeforeSend = max(0, roundDeadline.timeIntervalSinceNow)
                let outcome: Outcome
                if remainingBeforeSend > 0 {
                    outcome = try await AgentCommandHarness.offCooperativePool { try harness.wait(sendHandle, timeout: remainingBeforeSend) }
                } else {
                    outcome = .error("the shared council round deadline of \(roundDeadlineSeconds) seconds elapsed before this member's turn settled")
                }
                if CouncilFanout.didNotSettle(outcome) {
                    timedOut.append(seat)
                    continue
                }
                if !CouncilFanout.verdictSettled(outcome) {
                    // A blocked or no-turn outcome is not a verdict; the member
                    // is recorded honestly and the round moves on.
                    timedOut.append(seat)
                    continue
                }
                let transcript = try await AgentCommandHarness.offCooperativePool { try harness.read(sessionID) }
                let reply = CouncilFanout.reply(for: transcript)
                let verdictKey = CouncilFanout.verdictKey(for: reply)
                let seatDir = verdictsRoot.appendingPathComponent(advisor.seatName, isDirectory: true)
                try FileManager.default.createDirectory(at: seatDir, withIntermediateDirectories: true)
                let url = seatDir.appendingPathComponent(CouncilFanout.verdictFileName(), isDirectory: false)
                let payload = reply.trimmingCharacters(in: .whitespacesAndNewlines)
                // The verdict is the reply to the convening turn; when the
                // transcript cannot honestly carry that reply, no verdict is
                // reported for the member (never an invented one).
                if !payload.isEmpty {
                    try (payload + "\n").write(to: url, atomically: true, encoding: .utf8)
                    // REQ-core-45: a settled verdict appends to the advisor's
                    // council memory; a memory write failure is honest (it
                    // rides the round's error list) but never blocks the
                    // verdict or the ledger row.
                    if let memory {
                        do {
                            try memory.append(seat: seat, verdict: payload)
                        } catch {
                            errorReasons.append("\(seat): council memory append failed: \(error)")
                        }
                    }
                    // SOURCE 3 (xp-sources-1): the poll verdict IS the witnessed
                    // turn — the record carries the reviewer seat and the
                    // reviewed work, and the tob-only writer appends the
                    // review_verdict row for the reviewer. A self-review
                    // (reviewer == reviewed seat) records nothing and earns
                    // nothing.
                    var ledgerError: String? = nil
                    var reviewedSeat: String? = nil
                    var reviewedWorkItem: String? = nil
                    if let reviewedWork, !CouncilFanout.isSelfReview(reviewerSeat: advisor.seatName, reviewedSeat: reviewedWork.seat) {
                        reviewedSeat = reviewedWork.seat
                        reviewedWorkItem = CouncilFanout.reviewWorkItem(reviewedSeat: reviewedWork.seat, artifact: reviewedWork.artifact)
                        do {
                            let ledger = EvidenceLedger(env: ProcessInfo.processInfo.environment["TOB_LEDGER"], home: TobKit().homeDirectory)
                            if let workItem = reviewedWorkItem {
                                _ = try ledger.append(actor: advisor.seatName, kind: "review_verdict", claim: reply, evidence: workItem, workItem: workItem)
                            }
                        } catch {
                            ledgerError = String(describing: error)
                        }
                    }
                    verdicts.append(CouncilVerdict(
                        seat: advisor.seatName,
                        outcome: outcome,
                        reply: reply,
                        verdictKey: verdictKey,
                        verdictFile: url.path,
                        reviewedSeat: reviewedSeat,
                        reviewedWorkItem: reviewedWorkItem
                    ))
                    if let ledgerError {
                        ledgerErrors.append("\(advisor.seatName): \(ledgerError)")
                    }
                }
            } catch {
                // One advisor's error must not discard the answers already
                // collected: record it as an error WITH ITS REASON and keep the
                // round honest.
                errors.append(seat)
                errorReasons.append(String(describing: error))
                continue
            }
        }
        return CouncilRoundOutcome(verdicts: verdicts, timedOut: timedOut, errors: errors, errorReasons: errorReasons, ledgerErrors: ledgerErrors)
    }
}
