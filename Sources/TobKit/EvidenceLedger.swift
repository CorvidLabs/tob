import Foundation
import CryptoKit
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/**
 * The evidence ledger — tob's append-only, hash-chained record of the
 * award/evidence events behind the character layer (design §6; the ledger
 * first slice of party-cast-1's XP kinds from real records).
 *
 * One rule (design §1): every stat is computed from evidence, nothing is
 * hand-set. The ledger is the harness-boundary evidence store the design
 * named; this slice gives it the specified row shape, the chain and the
 * tob-only writer. The writer refuses to append when the chain is missing or
 * broken (fail loudly, never truncate); the panel reads the same file to
 * compute XP per actor from the award values.
 */

public enum EvidenceLedgerError: Error, Equatable, CustomStringConvertible {
    case unknownKind(String)
    case missingActor
    case missingClaim
    case missingEvidence
    case chainBreak(String)
    /// The ledger's final line is torn (a partial row the writer never finished):
    /// the read reports it, the write quarantines it under the append's lock.
    case tornLine(String)
    case unreadableLedger(String)
    case rowParse(String)
    case lockFailed(String)
    case headMismatch(String)
    /// The CI evidence source could not be read through the `gh` CLI: missing,
    /// unauthenticated or failing — the honest n/a, never an invented green run.
    case ciUnavailable(String)

    public var description: String {
        switch self {
        case .unknownKind(let kind):
            return "unknown ledger kind: \(kind)"
        case .missingActor:
            return "ledger append refused: missing actor"
        case .missingClaim:
            return "ledger append refused: missing claim"
        case .missingEvidence:
            return "ledger append refused: no citation no award (missing evidence)"
        case .chainBreak(let detail):
            return "ledger chain break: \(detail)"
        case .tornLine(let line):
            return "ledger torn final line: \(line)"
        case .unreadableLedger(let path):
            return "ledger unreadable: \(path)"
        case .rowParse(let detail):
            return "ledger row parse error: \(detail)"
        case .lockFailed(let path):
            return "ledger append refused: could not lock \(path)"
        case .headMismatch(let detail):
            return "ledger head mismatch: \(detail)"
        case .ciUnavailable(let reason):
            return "ledger ci: gh unavailable (\(reason)) — honest n/a, no award invented"
        }
    }
}

/// One append-only ledger event — the award/evidence row (design §6). The
/// explicit `work_item` is the task the award is for; `evidence` is the record
/// it cites. Legacy rows (written before the work item was explicit) carry it in
/// the evidence slot and decode with that fallback.
public struct EvidenceLedgerEvent: Sendable, Equatable, Codable {
    public let seq: Int
    public let ts: String
    public let actor: String
    public let kind: String
    public let workItem: String
    public let claim: String
    public let evidence: String
    public let witness: String
    public let prevHash: String
    /// Whether the actor's turn was witnessed (the xp-sources-1 witnessed-turn
    /// rule): a witnessed settle pays the fixed completion award; a bare done
    /// without one records the unwitnessed 0-XP row. Legacy rows (written before
    /// the field existed) decode as witnessed.
    public let witnessed: Bool

    public init(
        seq: Int,
        ts: String,
        actor: String,
        kind: String,
        workItem: String,
        claim: String,
        evidence: String,
        witness: String,
        prevHash: String,
        witnessed: Bool = true
    ) {
        self.seq = seq
        self.ts = ts
        self.actor = actor
        self.kind = kind
        self.workItem = workItem
        self.claim = claim
        self.evidence = evidence
        self.witness = witness
        self.prevHash = prevHash
        self.witnessed = witnessed
    }

    public enum CodingKeys: String, CodingKey {
        case seq, ts, actor, kind, workItem = "work_item", claim, evidence, witness
        case prevHash = "prev_hash"
        case witnessed
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        seq = try container.decode(Int.self, forKey: .seq)
        ts = try container.decode(String.self, forKey: .ts)
        actor = try container.decode(String.self, forKey: .actor)
        kind = try container.decode(String.self, forKey: .kind)
        workItem = try container.decodeIfPresent(String.self, forKey: .workItem) ?? container.decode(String.self, forKey: .evidence)
        claim = try container.decode(String.self, forKey: .claim)
        evidence = try container.decode(String.self, forKey: .evidence)
        witness = try container.decode(String.self, forKey: .witness)
        prevHash = try container.decode(String.self, forKey: .prevHash)
        witnessed = try container.decodeIfPresent(Bool.self, forKey: .witnessed) ?? true
    }
}

/// One award derived from a ledger event: who earned it (the beneficiary), the
/// evidence kind, the work item it cites, the award value, and the evidence.
public struct EvidenceAward: Sendable, Equatable {
    public let beneficiary: String
    public let kind: String
    public let workItem: String
    public let value: Int
    public let evidence: String

    public init(beneficiary: String, kind: String, workItem: String, value: Int, evidence: String) {
        self.beneficiary = beneficiary
        self.kind = kind
        self.workItem = workItem
        self.value = value
        self.evidence = evidence
    }
}

/// The one-award-per-`(beneficiary, kind, work-item)` rule over a set of ledger
/// events (design §4): a work item that clears several evidence kinds earns
/// several awards, one row each; nothing double-counts.
public enum EvidenceAwards {
    /// Derive the deduplicated award list from the ledger events, oldest seq
    /// first. An unknown kind earns nothing (the kind is refused at append).
    public static func awards(forEvents events: [EvidenceLedgerEvent], config: CharacterConfig = .default) -> [EvidenceAward] {
        var awards: [EvidenceAward] = []
        var seen = Set<String>()
        let sorted = events.sorted { $0.seq < $1.seq }
        for event in sorted {
            guard let value = EvidenceLedger.awardValue(forEvent: event, config: config) else { continue }
            let beneficiary = event.actor
            let workItem = event.workItem
            let key = "\(beneficiary)|\(event.kind)|\(workItem)"
            if !seen.insert(key).inserted {
                // F10 (Leif-confirmed): a witnessed settle wins over an earlier
                // bare (unwitnessed) row for the same (beneficiary, kind, work
                // item) — the later witnessed evidence replaces the bare 0-XP
                // row instead of being deduped away behind it.
                if event.witnessed, let existing = awards.firstIndex(where: { "\($0.beneficiary)|\($0.kind)|\($0.workItem)" == key }), value > awards[existing].value {
                    awards[existing] = EvidenceAward(beneficiary: beneficiary, kind: event.kind, workItem: workItem, value: value, evidence: event.evidence)
                }
                continue
            }
            awards.append(EvidenceAward(beneficiary: beneficiary, kind: event.kind, workItem: workItem, value: value, evidence: event.evidence))
        }
        return awards
    }
}

/// The ledger store: the append-only hash chain at
/// `~/.local/share/tob/ledger/events.jsonl` (user-level, outside every repo).
public final class EvidenceLedger: @unchecked Sendable {
    private let root: URL
    private let fileManager: FileManager
    private let lockQueue = DispatchQueue(label: "tob.evidenceledger", qos: .userInitiated)

    /// The cross-process lock file guarding the append-only ledger: one writer
    /// at a time across tob processes (flock(LOCK_EX) on the ledger's lock file).
    private static let lockFileName = "events.jsonl.lock"

    /// The ledger directory: `~/.local/share/tob/ledger`, overridable with the
    /// `TOB_LEDGER` environment variable (tests pass a temp directory).
    public static func ledgerDirectory(env: String? = nil, home: URL) -> URL {
        var raw = home.appendingPathComponent(".local/share/tob/ledger", isDirectory: true).path
        if let env, !env.isEmpty { raw = env }
        return URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: true)
    }

    /// The ledger file: `<ledger directory>/events.jsonl`.
    public static func eventsURL(env: String? = nil, home: URL) -> URL {
        ledgerDirectory(env: env, home: home).appendingPathComponent("events.jsonl", isDirectory: false)
    }

    /// The stored head hash file: `<ledger directory>/head`. The head is the
    /// last row's hash (the genesis hash while the ledger is empty) and is what
    /// `tob ledger verify` checks the re-walked chain against.
    public static func headURL(env: String? = nil, home: URL) -> URL {
        ledgerDirectory(env: env, home: home).appendingPathComponent("head", isDirectory: false)
    }

    /// The stored head hash of the ledger at `env` / under `home`.
    public static func headHash(env: String? = nil, home: URL) throws -> String {
        let url = headURL(env: env, home: home)
        if FileManager.default.fileExists(atPath: url.path) {
            let text = try String(contentsOf: url, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty { return text }
        }
        return EvidenceLedger.genesisHash()
    }

    /// The tob witness: the writing process, the tob version string.
    public static func witness() -> String { "tob/\(TobKit.version)" }

    /// The hash a first (genesis) row chains from.
    public static func genesisHash() -> String { sha256Hex("tob-ledger-genesis") }

    /// The sha256 hex digest of a string (the chain hash input).
    public static func sha256Hex(_ text: String) -> String { sha256Hex(Data(text.utf8)) }

    /// The sha256 hex digest of a byte string (the chain hash input).
    public static func sha256Hex(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    /// The hash of one ledger line as written: sha256 of the line's bytes, not
    /// of a re-encoding of the decoded row (REQ-core-38: hash as written).
    public static func hash(ofLine line: String) -> String { sha256Hex(Data(line.utf8)) }

    /// The hash of one ledger row: sha256 of its line as written.
    public static func hash(of event: EvidenceLedgerEvent) -> String { hash(ofLine: Self.line(of: event)) }

    /// The ledger-assigned monotonic ISO-8601 UTC timestamp of a new row.
    public static func iso8601Now() -> String {
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.string(from: Date())
    }

    /// The fixed award sizes of the binary (design §4 / REQ-core-38): completion
    /// 40xp, review verdict 15xp, scorecard sample 0 (feeds stats, not xp).
    public static let completionAward = 40
    public static let reviewVerdictAward = 15
    public static let scorecardSampleAward = 0
    /// XP source 5 (REQ-core-41, Leif's 2026-11-28 interview): one witnessed
    /// correct-usage row pays 2 — a day of heavy dogfooding (the 20-row cap)
    /// stays worth about half a quest completion, so busywork never dominates.
    public static let usageAward = 2
    /// The daily cap on PAID usage rows per actor (REQ-core-41): row 21 in a
    /// UTC day records the honest 0-XP capped row.
    public static let usageDailyCap = 20

    /// The award value of a ledger kind (design §4): completion 40, review
    /// verdict 15, scorecard sample 0. Nil for an unknown kind. The award sizes
    /// are fixed in the binary (REQ-core-38) and are never read from a profile.
    public static func awardValue(forKind kind: String, config: CharacterConfig = .default) -> Int? {
        switch kind {
        case "completion":
            return EvidenceLedger.completionAward
        case "review_verdict":
            return EvidenceLedger.reviewVerdictAward
        case "usage":
            return EvidenceLedger.usageAward
        case "scorecard_sample":
            return EvidenceLedger.scorecardSampleAward
        default:
            return nil
        }
    }

    /// The award value of one ledger event: the kind's fixed award, except that a
    /// completion whose turn was NOT witnessed (the bare quest/sub-done the
    /// witnessed-turn rule leaves unwitnessed) earns the unwitnessed 0-XP row, and
    /// a usage row past the daily cap earns the capped 0-XP row (REQ-core-41).
    public static func awardValue(forEvent event: EvidenceLedgerEvent, config: CharacterConfig = .default) -> Int? {
        guard let value = EvidenceLedger.awardValue(forKind: event.kind, config: config) else { return nil }
        if event.kind == "completion" && !event.witnessed { return 0 }
        if event.kind == "usage" && !event.witnessed { return 0 }
        return value
    }

    /// The v1 award kinds of the ledger.
    public static func knownKinds() -> [String] { ["completion", "review_verdict", "scorecard_sample", "usage"] }

    /// Whether `kind` is a v1 award kind.
    public static func isKnownKind(_ kind: String) -> Bool { awardValue(forKind: kind) != nil }

    /// One CI green run as read from the `gh` CLI: the run's database id, its
    /// conclusion and the head sha it ran on.
    public struct EvidenceGreenRun: Sendable, Equatable, Codable {
        public let databaseId: Double?
        public let conclusion: String?
        public let headSha: String?

        public init(databaseId: Double? = nil, conclusion: String? = nil, headSha: String? = nil) {
            self.databaseId = databaseId
            self.conclusion = conclusion
            self.headSha = headSha
        }
    }

    /// One pull request as returned by the `gh api` read that maps a CI run's
    /// head sha to the pull request that delivered it.
    public struct CiPullRequest: Codable {
        public let number: Int
    }

    /// One changed-file entry as returned by `gh pr view <n> --json files`.
    public struct CiPullFile: Codable {
        public let path: String
    }

    /// The green runs of one repository, read through the already-authenticated
    /// `gh` CLI (`gh run list --repo <repo> --limit <limit> --json
    /// databaseId,conclusion,headSha`): no token configuration, no secret printed
    /// or stored. A missing / unauthenticated / failing `gh` yields the honest
    /// n/a (`.ciUnavailable`) — never an invented green run.
    public static func greenRuns(repo: String, limit: Int, environment: [String: String] = ProcessInfo.processInfo.environment, currentDirectory: URL? = nil) throws -> [EvidenceGreenRun] {
        let executable = Shell.resolveExecutable("gh") ?? "gh"
        let result: Shell.Result
        do {
            result = try Shell.run(executable, arguments: ["run", "list", "--repo", repo, "--limit", "\(limit)", "--json", "databaseId,conclusion,headSha"], currentDirectory: currentDirectory, environment: environment)
        } catch {
            throw EvidenceLedgerError.ciUnavailable("gh could not be run: \(error)")
        }
        guard result.exitCode == 0 else { throw EvidenceLedgerError.ciUnavailable("gh exited \(result.exitCode)") }
        return EvidenceLedger.greenRuns(in: result.standardOutput)
    }

    /// The green runs in one `gh run list --json` payload, parsed leniently: a
    /// payload that is not the expected run array yields no green run — the read
    /// is best-effort and fails honest, never crashing or inventing a run.
    public static func greenRuns(in json: String) -> [EvidenceGreenRun] {
        guard let data = json.data(using: .utf8) else { return [] }
        guard let runs = try? JSONDecoder().decode([EvidenceGreenRun].self, from: data) else { return [] }
        return runs
    }

    /// Whether one CI run is green (its conclusion settled the run successfully).
    public static func isGreen(_ run: EvidenceGreenRun) -> Bool {
        guard let conclusion = run.conclusion?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(), !conclusion.isEmpty else { return false }
        return conclusion == "success"
    }

    /// Whether one changed file path is a test file — the test-addition half
    /// of the ci-sync test gate: a path whose component names a test directory
    /// (`Tests/…`, `TobKitTests`) or whose file name ends in `Tests.swift`.
    public static func isTestPath(_ path: String) -> Bool {
        let components = path.split(separator: "/").map { $0.lowercased() }
        if components.contains(where: { $0 == "tests" }) { return true }
        if let last = components.last, last.hasSuffix("tests.swift") { return true }
        return false
    }

    /// The CI green-run pay (source 4): a green run whose head delivered work
    /// pays the authoring seat once for that delivered work item — one award per
    /// `(beneficiary, kind, work item)`, so a repeated green run for the same
    /// delivered work pays once. Nil when the run is not green or the run does
    /// not name a delivered head.
    public static func ciAward(beneficiary seat: String, greenRun run: EvidenceGreenRun, kind: String = "completion") -> EvidenceAward? {
        guard isGreen(run) else { return nil }
        guard let databaseId = run.databaseId, databaseId > 0, let headSha = run.headSha, !headSha.isEmpty else { return nil }
        return EvidenceAward(beneficiary: seat, kind: kind, workItem: headSha, value: awardValue(forKind: kind) ?? 0, evidence: "ci:\(Int(databaseId))")
    }

    /// The changed file paths of one CI run's delivered work, read through the
    /// already-authenticated `gh` CLI (no new token, no secret printed): the run's
    /// head sha maps to the pull request that delivered it, and that pull's files
    /// are listed. Returns nil when the read cannot be performed — the honest n/a
    /// the caller renders, never an invented award.
    public static func changedFiles(repo: String, run: EvidenceGreenRun, environment: [String: String] = ProcessInfo.processInfo.environment, currentDirectory: URL? = nil) throws -> [String]? {
        let executable = Shell.resolveExecutable("gh") ?? "gh"
        guard let headSha = run.headSha, !headSha.isEmpty else { return nil }
        let pullsData = try ghAPIData(executable: executable, arguments: ["api", "repos/\(repo)/pulls?head=\(headSha)"], environment: environment, currentDirectory: currentDirectory)
        guard let pullsData, let pulls = try? JSONDecoder().decode([EvidenceLedger.CiPullRequest].self, from: pullsData), let first = pulls.first, first.number > 0 else { return nil }
        let filesData = try ghAPIData(executable: executable, arguments: ["pr", "view", "\(first.number)", "--repo", repo, "--json", "files"], environment: environment, currentDirectory: currentDirectory)
        guard let filesData, let files = try? JSONDecoder().decode([EvidenceLedger.CiPullFile].self, from: filesData) else { return nil }
        let paths = files.map { $0.path }.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        return paths
    }

    /// Run one `gh` invocation and return its standard output as data; nil when
    /// gh could not be run or exited non-zero (the honest n/a the callers render).
    private static func ghAPIData(executable: String, arguments: [String], environment: [String: String], currentDirectory: URL?) throws -> Data? {
        let result = try Shell.run(executable, arguments: arguments, currentDirectory: currentDirectory, environment: environment)
        guard result.exitCode == 0 else { return nil }
        guard let data = result.standardOutput.data(using: .utf8) else { return nil }
        return data
    }

    /// Split an old-style receipt that carries its artifact reference after an
    /// em dash (`<claim> — <artifact>`): the claim is the text before the dash,
    /// the artifact reference after it. A receipt with no dash yields its whole
    /// text as the claim and no evidence — refused later by the no-citation
    /// rule, never silently awarded.
    public static func claimAndEvidence(of text: String) -> (claim: String, evidence: String?) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let range = trimmed.range(of: "\u{2014}") else { return (trimmed, nil) }
        let claim = String(trimmed[..<range.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
        let evidence = String(trimmed[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
        return (claim, evidence.isEmpty ? nil : evidence)
    }

    public init(env: String? = nil, home: URL, fileManager: FileManager = FileManager.default) {
        var raw = home.appendingPathComponent(".local/share/tob/ledger", isDirectory: true).path
        if let env, !env.isEmpty { raw = env }
        self.root = URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: true)
        self.fileManager = fileManager
    }

    /// The ledger root this instance writes under.
    public var rootURL: URL { root }

    /// The append-only ledger file of this instance.
    public func eventsURL() -> URL { root.appendingPathComponent("events.jsonl", isDirectory: false) }

    /// The stored head hash file of this instance: the last row's hash, or the
    /// genesis hash when the ledger has no rows yet.
    public func headURL() -> URL { root.appendingPathComponent("head", isDirectory: false) }

    /// The stored head hash of this instance: the last row's hash, or the
    /// genesis hash when the ledger has no rows yet.
    public func readHead() throws -> String {
        let url = headURL()
        if FileManager.default.fileExists(atPath: url.path) {
            let text = try String(contentsOf: url, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty { return text }
        }
        return EvidenceLedger.genesisHash()
    }

    /// Store the head hash of this instance: the last line's hash as written.
    /// The head sits next to events.jsonl with the same write access — it is a
    /// fast tripwire, not an out-of-band anchor; `verify` fails closed on any
    /// mismatch (the honest "unverified" wording stays).
    public func writeHead(_ hash: String) throws {
        try hash.write(to: headURL(), atomically: true, encoding: .utf8)
    }

    /// Read the ledger: the hash chain, in seq order. A missing file is the
    /// honest empty ledger; a row that breaks the chain, a bad seq or an
    /// unreadable file throws (never a silent truncate or skip). A torn final
    /// line is REPORTED, never repaired by a read: a read-only path must not
    /// rewrite the file (a read racing an append would see a partial last line
    /// and swap the file out from under the writer — corvid-agent #58 finding 1).
    /// Repair happens only under the append's flock.
    public func loadEvents() throws -> [EvidenceLedgerEvent] { try self.readLedger().events }

    /// One read of the ledger: the valid hash-chain events plus what was found.
    /// A torn final line is reported (quarantineURL nil — repair is a writer's
    /// job, under the lock) and never silently rewritten into the chain.
    public func readLedger() throws -> EvidenceLedgerRead {
        let url = eventsURL()
        guard fileManager.fileExists(atPath: url.path) else { return EvidenceLedgerRead(events: []) }
        let contents: String
        do {
            contents = try String(contentsOf: url, encoding: .utf8)
        } catch {
            throw EvidenceLedgerError.unreadableLedger(url.path)
        }
        var rawLines = contents.components(separatedBy: "\n")
        if let last = rawLines.last, last.isEmpty { rawLines.removeLast() }
        let walk = try self.walkLedger(rawLines: rawLines, url: url)
        // F7: a mid-file chain break keeps the valid prefix visible — the read
        // reports the break, and the caller (the panel) keeps the rows it did
        // read instead of erasing them from the panel.
        if let chainError = walk.chainError { throw chainError }
        // Pure read: report the torn line; never write (repair is a writer's
        // job, under the append's flock — see repairTornLineLocked).
        return EvidenceLedgerRead(events: walk.events, tornLine: walk.tornLine, quarantineURL: nil, lastLine: walk.lastLine)
    }

    /// F7 (v0.4.0 review MEDIUM): one read that KEEPS the valid prefix of the
    /// chain when it breaks mid-file and reports the break — the agent status
    /// panel reads through here so a mid-file break renders the rows it did
    /// read, next to the honest unverified marker, instead of dropping them.
    public func readLedgerPreservingValidPrefix() throws -> (events: [EvidenceLedgerEvent], error: Error?) {
        let url = eventsURL()
        guard fileManager.fileExists(atPath: url.path) else { return ([], nil) }
        let contents: String
        do {
            contents = try String(contentsOf: url, encoding: .utf8)
        } catch {
            throw EvidenceLedgerError.unreadableLedger(url.path)
        }
        var rawLines = contents.components(separatedBy: "\n")
        if let last = rawLines.last, last.isEmpty { rawLines.removeLast() }
        let walk = try self.walkLedger(rawLines: rawLines, url: url)
        return (walk.events, walk.chainError)
    }

    /// The hash-chain walk over the ledger's raw lines: the valid events before
    /// the break (or before the torn final line), the torn line and the last
    /// valid line, plus the chain error that stopped the walk (nil when the
    /// chain held).
    private func walkLedger(rawLines: [String], url: URL) throws -> LedgerWalk {
        var events: [EvidenceLedgerEvent] = []
        var prevHash = EvidenceLedger.genesisHash()
        var expectedSeq = 1
        var tornLine: String? = nil
        var lastLine: String? = nil
        var chainError: Error? = nil
        if !rawLines.isEmpty {
            let lastIndex = rawLines.count - 1
            for (index, raw) in rawLines.enumerated() {
                let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                if line.isEmpty { continue }
                guard let data = line.data(using: .utf8) else { throw EvidenceLedgerError.rowParse(url.path) }
                let event: EvidenceLedgerEvent
                do {
                    event = try JSONDecoder().decode(EvidenceLedgerEvent.self, from: data)
                } catch {
                    if index == lastIndex {
                        tornLine = line
                        break
                    }
                    throw EvidenceLedgerError.rowParse(url.path)
                }
                if event.seq != expectedSeq {
                    chainError = EvidenceLedgerError.chainBreak("seq \(event.seq) after \(expectedSeq - 1)")
                    break
                }
                if event.prevHash != prevHash {
                    chainError = EvidenceLedgerError.chainBreak("prev_hash mismatch at seq \(event.seq)")
                    break
                }
                // Chain from the line AS WRITTEN (REQ-core-38: hash each line
                // as written, not a re-encoding of it) — legacy rows written
                // before work_item decode back with a fallback field and would
                // otherwise fail their own chain.
                prevHash = EvidenceLedger.hash(ofLine: line)
                expectedSeq += 1
                events.append(event)
                lastLine = line
            }
        }
        return LedgerWalk(events: events, tornLine: tornLine, lastLine: lastLine, chainError: chainError)
    }

    /// The outcome of one ledger walk: the valid events before the break (or
    /// before the torn final line), the torn line and the last valid line.
    private struct LedgerWalk {
        var events: [EvidenceLedgerEvent]
        var tornLine: String?
        var lastLine: String?
        var chainError: Error?
        init(events: [EvidenceLedgerEvent], tornLine: String? = nil, lastLine: String? = nil, chainError: Error? = nil) {
            self.events = events
            self.tornLine = tornLine
            self.lastLine = lastLine
            self.chainError = chainError
        }
    }

    /// Verify the ledger: re-walk the hash chain and check it against the
    /// stored head hash (the last row's hash, or the genesis hash for an empty
    /// ledger). Catches last-row edits, truncation, forged appended rows and
    /// whole-file replacement — the stored head is the anchor an agent cannot
    /// rewrite history against.
    public func verify() throws -> [EvidenceLedgerEvent] {
        let head = try self.readHead()
        let ledger = try self.readLedger()
        // F11: a torn final line is REPORTED by the verify, never silently
        // walked past — the last row never landed whole, so the chain cannot
        // honestly hold.
        if let tornLine = ledger.tornLine {
            throw EvidenceLedgerError.tornLine(tornLine)
        }
        let events = ledger.events
        // The head is the hash of the last line AS WRITTEN (REQ-core-38), the
        // same bytes a new row chains from.
        let computedHead = ledger.lastLine.map { EvidenceLedger.hash(ofLine: $0) } ?? EvidenceLedger.genesisHash()
        guard computedHead == head else {
            throw EvidenceLedgerError.headMismatch("stored head \(head) does not match the recomputed head \(computedHead) at seq \(events.last?.seq ?? 0)")
        }
        return events
    }

        /// F2 (v0.4.0 review HIGH): the stored head is the anchor the next row
    /// chains from. A write whose stored head does not match the recomputed
    /// chain refuses loudly and leaves both files alone — the file is never
    /// truncated or rewritten behind a chain it did not verify, so a tampered
    /// chain can never be quietly adopted by the next pay.
    private func assertHeadMatches(_ read: EvidenceLedgerRead) throws {
        let computedHead = read.lastLine.map { EvidenceLedger.hash(ofLine: $0) } ?? EvidenceLedger.genesisHash()
        let storedHead = try self.readHead()
        guard computedHead == storedHead else {
            throw EvidenceLedgerError.headMismatch("stored head \(storedHead) does not match the recomputed head \(computedHead) at seq \(read.events.last?.seq ?? 0)")
        }
    }

    /// Append one event to the ledger (tob-only writer): require claim + evidence
    /// + actor (no citation no award), require a known kind, re-validate the
    /// chain, then append under the ledger's serial lock. A broken chain refuses
    /// the append loudly — the file is never truncated or rewritten behind the
    /// chain. The serial queue is the single-writer lock for the ledger file.
    @discardableResult
    public func append(actor: String, kind: String, claim: String, evidence: String, workItem: String? = nil, witnessed: Bool = true) throws -> EvidenceLedgerEvent {
        let cleanActor = actor.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanClaim = claim.trimmingCharacters(in: .whitespacesAndNewlines)
        var finalClaim = cleanClaim
        var finalEvidence = evidence.trimmingCharacters(in: .whitespacesAndNewlines)
        if finalEvidence.isEmpty {
            // An old receipt may carry its artifact reference after the em dash;
            // the claim before it is the claim, the reference the evidence.
            let split = EvidenceLedger.claimAndEvidence(of: cleanClaim)
            finalClaim = split.claim
            finalEvidence = split.evidence ?? ""
        }
        let finalWorkItem = (workItem ?? finalEvidence).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanActor.isEmpty else { throw EvidenceLedgerError.missingActor }
        guard !finalClaim.isEmpty else { throw EvidenceLedgerError.missingClaim }
        guard !finalEvidence.isEmpty else { throw EvidenceLedgerError.missingEvidence }
        guard EvidenceLedger.isKnownKind(kind) else { throw EvidenceLedgerError.unknownKind(kind) }

        return try lockQueue.sync {
            // Cross-process serialisation: one writer at a time across tob
            // processes (flock(LOCK_EX) on the ledger's lock file) around the
            // load → compute seq/prev_hash → append sequence.
            let url = self.eventsURL()
            let dir = url.deletingLastPathComponent()
            if !self.fileManager.fileExists(atPath: dir.path) { try self.fileManager.createDirectory(at: dir, withIntermediateDirectories: true) }
            let lockURL = dir.appendingPathComponent(EvidenceLedger.lockFileName, isDirectory: false)
            let lockFD = try EvidenceLedger.openLockFile(at: lockURL)
            defer { close(lockFD) }
            if flock(lockFD, LOCK_EX) != 0 { throw EvidenceLedgerError.lockFailed(lockURL.path) }
            var read = try self.readLedger()
            // Repair a torn final line under the lock (never from a read): the
            // torn bytes are quarantined to a side file, the valid prefix is
            // written back, and the read is redone from the repaired file.
            if read.tornLine != nil {
                try self.repairTornLineLocked()
                read = try self.readLedger()
            }
            // F2: refuse loudly when the stored head no longer matches the
            // recomputed chain — the write never happens and the files are left
            // alone.
            try self.assertHeadMatches(read)
            let events = read.events
            let seq = (events.last?.seq ?? 0) + 1
            // Chain from the last line AS WRITTEN (REQ-core-38).
            let prevHash = read.lastLine.map { EvidenceLedger.hash(ofLine: $0) } ?? EvidenceLedger.genesisHash()
            let event = EvidenceLedgerEvent(
                seq: seq,
                ts: EvidenceLedger.iso8601Now(),
                actor: cleanActor,
                kind: kind,
                workItem: finalWorkItem,
                claim: finalClaim,
                evidence: finalEvidence,
                witness: EvidenceLedger.witness(),
                prevHash: prevHash,
                witnessed: witnessed
            )
            let line = Self.line(of: event) + "\n"
            try self.appendLine(line, to: url)
            try self.writeHead(EvidenceLedger.hash(of: event))
            return event
        }
    }

    /// SOURCE 1 (xp-sources-1): the tob-only writer records a SETTLED completion
    /// — the writing process (the witness, `tob/<version>`) appends under the
    /// ledger's flock, kind completion, the fixed completion award (40); the
    /// settle that called it is the witnessed turn this row attests.
    @discardableResult
    public func recordCompletion(actor: String, workItem: String, claim: String, evidence: String) throws -> EvidenceLedgerEvent {
        try self.append(actor: actor, kind: "completion", claim: claim, evidence: evidence, workItem: workItem)
    }

    /// SOURCE 2 (xp-sources-1, the Leif-confirmed witnessed-turn rule): the bare
    /// quest/sub-done that no witnessed settled turn backs records the 0-XP
    /// unwitnessed row — kind completion, the unwitnessed award value (0), plainly
    /// marked unwitnessed, under the ledger's flock, witness tob/<version>.
    @discardableResult
    public func recordUnwitnessed(actor: String, workItem: String) throws -> EvidenceLedgerEvent {
        try self.append(actor: actor, kind: "completion", claim: "unwitnessed", evidence: workItem, workItem: workItem, witnessed: false)
    }

    /// SOURCE 5 (usage-xp-1, REQ-core-41): one witnessed correct-usage row —
    /// kind usage, award 2, work item `usage:<verb>:<target>`, the invoking tob
    /// process the witness. Dedup rides the one-award-per-(beneficiary, kind,
    /// work item) rule the pay site enforces before calling.
    @discardableResult
    public func recordUsage(actor: String, workItem: String) throws -> EvidenceLedgerEvent {
        try self.append(actor: actor, kind: "usage", claim: "correct tob usage", evidence: workItem, workItem: workItem)
    }

    /// SOURCE 5 (usage-xp-1, review finding 4): one atomic usage pay — dedup,
    /// the cap count and the append all run under the ledger's serial lock (the
    /// flock around load→compute→append), so two concurrent tob processes with
    /// the same claim/verb/target cannot double-pay and a day cannot pass 20
    /// paid rows through a race. Returns what happened: `.paid` (2 XP row),
    /// `.duplicate` (this exact write already paid), or `.capped` (0-XP row
    /// appended).
    public enum UsagePayOutcome: Sendable, Equatable {
        case paid, duplicate, capped
    }

    public func recordUsageOnce(actor: String, workItem: String, day: String) throws -> UsagePayOutcome {
        // Cheap pre-checks outside the lock keep the common no-pay paths
        // lock-free; the decision itself is remade inside the locked section.
        return try lockQueue.sync {
            let url = self.eventsURL()
            let dir = url.deletingLastPathComponent()
            if !self.fileManager.fileExists(atPath: dir.path) { try self.fileManager.createDirectory(at: dir, withIntermediateDirectories: true) }
            let lockURL = dir.appendingPathComponent(EvidenceLedger.lockFileName, isDirectory: false)
            let lockFD = try EvidenceLedger.openLockFile(at: lockURL)
            defer { close(lockFD) }
            if flock(lockFD, LOCK_EX) != 0 { throw EvidenceLedgerError.lockFailed(lockURL.path) }
            // Mirror append: repair a torn final line under the lock before any
            // decision, then read from the repaired file (review finding 2).
            var read = try self.readLedger()
            if read.tornLine != nil {
                try self.repairTornLineLocked()
                read = try self.readLedger()
            }
            // F2: refuse loudly when the stored head no longer matches the
            // recomputed chain — the pay never happens and the files are left
            // alone.
            try self.assertHeadMatches(read)
            let events = read.events
            // F9 (Leif-confirmed): one capped row per (seat, work item, UTC day) —
            // the dedup key carries the UTC day too, so a repeat of the same write
            // that already paid (or already capped) is a duplicate, while distinct
            // targets each get their own capped row.
            if events.contains(where: { $0.actor == actor && $0.kind == "usage" && $0.workItem == workItem && EvidenceLedger.utcDay(of: $0.ts) == day }) {
                return .duplicate
            }
            let paidToday = events.filter { $0.actor == actor && $0.kind == "usage" && $0.witnessed && EvidenceLedger.utcDay(of: $0.ts) == day }.count
            let seq = (events.last?.seq ?? 0) + 1
            let prevHash = read.lastLine.map { EvidenceLedger.hash(ofLine: $0) } ?? EvidenceLedger.genesisHash()
            if paidToday >= EvidenceLedger.usageDailyCap {
                let event = EvidenceLedgerEvent(seq: seq, ts: EvidenceLedger.iso8601Now(), actor: actor, kind: "usage", workItem: workItem, claim: "capped", evidence: workItem, witness: EvidenceLedger.witness(), prevHash: prevHash, witnessed: false)
                try self.appendLine(Self.line(of: event) + "\n", to: url)
                try self.writeHead(EvidenceLedger.hash(of: event))
                return .capped
            }
            let event = EvidenceLedgerEvent(seq: seq, ts: EvidenceLedger.iso8601Now(), actor: actor, kind: "usage", workItem: workItem, claim: "correct tob usage", evidence: workItem, witness: EvidenceLedger.witness(), prevHash: prevHash, witnessed: true)
            try self.appendLine(Self.line(of: event) + "\n", to: url)
            try self.writeHead(EvidenceLedger.hash(of: event))
            return .paid
        }
    }

    /// SOURCE 5 (usage-xp-1): the capped row — usage past the 20-row UTC-day
    /// cap records the honest 0-XP row, plainly marked capped, under the
    /// ledger's flock.
    @discardableResult
    public func recordCappedUsage(actor: String, workItem: String) throws -> EvidenceLedgerEvent {
        try self.append(actor: actor, kind: "usage", claim: "capped", evidence: workItem, workItem: workItem, witnessed: false)
    }

    /// SOURCE 5 (usage-xp-1): how many PAID usage rows the actor already has in
    /// the UTC day containing `date` — the cap check the pay site runs before
    /// paying. Unwitnessed (capped) rows never count toward the cap.
    public func paidUsageCount(actor: String, day: String) throws -> Int {
        let events = try self.loadEvents()
        return events.filter { event in
            event.actor == actor
                && event.kind == "usage"
                && event.witnessed
                && EvidenceLedger.utcDay(of: event.ts) == day
        }.count
    }

    /// The UTC day (yyyy-mm-dd) of one ledger timestamp.
    public static func utcDay(of timestamp: String) -> String {
        return String(timestamp.prefix(10))
    }

    /// A stable short key for free-text usage targets (REQ-core-41, review
    /// finding 7): the 12-hex sha256 prefix — same text keys the same, long or
    /// sensitive prose never lands raw in the hash-chained ledger.
    public static func shortHash(of text: String) -> String {
        let digest = SHA256.hash(data: Data(text.utf8))
        return digest.prefix(6).map { String(format: "%02x", $0) }.joined()
    }

    /// SOURCE 5 (usage-xp-1): whether the actor already holds a paid usage row
    /// for this exact work item — the append-time dedup the pay site runs so
    /// repeating the same write never pays twice (REQ-core-41).
    public func hasUsageAward(actor: String, workItem: String) throws -> Bool {
        let events = try self.loadEvents()
        return events.contains { $0.actor == actor && $0.kind == "usage" && $0.workItem == workItem && $0.witnessed }
    }

    /// Open the ledger's cross-process lock file and return its file
    /// descriptor (the caller closes it; the advisory lock is released on close).
    private static func openLockFile(at url: URL) throws -> Int32 {
        let fd = open(url.path, O_RDWR | O_CREAT, 0o644)
        if fd < 0 { throw EvidenceLedgerError.lockFailed(url.path) }
        return fd
    }

    /// The single ledger row as one JSON line.
    static func line(of event: EvidenceLedgerEvent) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(event), let text = String(data: data, encoding: .utf8) else { return "{}" }
        return text
    }

    /// Quarantine a torn final line and write back the valid prefix — ONLY
    /// callable while the flock is held (append holds it). Reports what it did
    /// by returning the quarantine path.
    @discardableResult
    private func repairTornLineLocked() throws -> URL? {
        let url = eventsURL()
        guard fileManager.fileExists(atPath: url.path) else { return nil }
        let contents = try String(contentsOf: url, encoding: .utf8)
        var rawLines = contents.components(separatedBy: "\n")
        if let last = rawLines.last, last.isEmpty { rawLines.removeLast() }
        guard let torn = rawLines.last, !torn.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              (try? JSONDecoder().decode(EvidenceLedgerEvent.self, from: Data(torn.utf8))) == nil else { return nil }
        let dir = url.deletingLastPathComponent()
        let quarantineDir = dir.appendingPathComponent("quarantine", isDirectory: true)
        try fileManager.createDirectory(at: quarantineDir, withIntermediateDirectories: true)
        let quarantined = quarantineDir.appendingPathComponent("\(UUID().uuidString).jsonl", isDirectory: false)
        try Data(torn.utf8).write(to: quarantined, options: .atomic)
        let validPrefix = rawLines.dropLast().map { $0 + "\n" }.joined()
        try validPrefix.write(to: url, atomically: true, encoding: .utf8)
        return quarantined
    }

    /// Append one line to the ledger file under the ledger's serial lock: open
    /// for writing, seek to the end, one write — append-only (never a
    /// read-modify-write rewrite that races) and never a doubled trailing
    /// newline (the row carries its own newline).
    private func appendLine(_ line: String, to url: URL) throws {
        let dir = url.deletingLastPathComponent()
        if !fileManager.fileExists(atPath: dir.path) { try fileManager.createDirectory(at: dir, withIntermediateDirectories: true) }
        if !fileManager.fileExists(atPath: url.path) { try fileManager.createFile(atPath: url.path, contents: nil) }
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        var size: UInt64 = 0
        if let attrs = try? fileManager.attributesOfItem(atPath: url.path), let number = attrs[.size] as? NSNumber {
            size = number.uint64Value
        }
        try handle.seek(toOffset: size)
        handle.write(Data((line).utf8))
    }
}

/// The outcome of one ledger read: the valid hash-chain events, plus the torn
/// final line found (and, once repaired, quarantined) when one was present.
public struct EvidenceLedgerRead: Equatable {
    public let events: [EvidenceLedgerEvent]
    public let tornLine: String?
    public let quarantineURL: URL?
    /// The last valid line AS WRITTEN (the chain head's raw bytes); nil for an
    /// empty ledger. New rows chain from its hash — hash each line as written.
    public let lastLine: String?

    public init(events: [EvidenceLedgerEvent], tornLine: String? = nil, quarantineURL: URL? = nil, lastLine: String? = nil) {
        self.events = events
        self.tornLine = tornLine
        self.quarantineURL = quarantineURL
        self.lastLine = lastLine
    }
}
