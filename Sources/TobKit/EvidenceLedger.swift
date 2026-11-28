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
    case unreadableLedger(String)
    case rowParse(String)
    case lockFailed(String)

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
        case .unreadableLedger(let path):
            return "ledger unreadable: \(path)"
        case .rowParse(let detail):
            return "ledger row parse error: \(detail)"
        case .lockFailed(let path):
            return "ledger append refused: could not lock \(path)"
        }
    }
}

/// One append-only ledger event — the award/evidence row (design §6).
public struct EvidenceLedgerEvent: Sendable, Equatable, Codable {
    public let seq: Int
    public let ts: String
    public let actor: String
    public let kind: String
    public let claim: String
    public let evidence: String
    public let witness: String
    public let prevHash: String

    public init(
        seq: Int,
        ts: String,
        actor: String,
        kind: String,
        claim: String,
        evidence: String,
        witness: String,
        prevHash: String
    ) {
        self.seq = seq
        self.ts = ts
        self.actor = actor
        self.kind = kind
        self.claim = claim
        self.evidence = evidence
        self.witness = witness
        self.prevHash = prevHash
    }

    public enum CodingKeys: String, CodingKey {
        case seq, ts, actor, kind, claim, evidence, witness
        case prevHash = "prev_hash"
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
            guard let value = EvidenceLedger.awardValue(forKind: event.kind, config: config) else { continue }
            let beneficiary = event.actor
            let workItem = event.evidence
            let key = "\(beneficiary)|\(event.kind)|\(workItem)"
            if !seen.insert(key).inserted { continue }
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

    /// The append-only ledger file: `<ledger directory>/events.jsonl`.
    public static func eventsURL(env: String? = nil, home: URL) -> URL {
        ledgerDirectory(env: env, home: home).appendingPathComponent("events.jsonl", isDirectory: false)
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

    /// The hash of one ledger row: sha256 of its canonical JSON.
    public static func hash(of event: EvidenceLedgerEvent) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(event), let text = String(data: data, encoding: .utf8) else { return sha256Hex("{}") }
        return sha256Hex(text)
    }

    /// The ledger-assigned monotonic ISO-8601 UTC timestamp of a new row.
    public static func iso8601Now() -> String {
        let formatter = ISO8601DateFormatter()
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.string(from: Date())
    }

    /// The award value of a ledger kind (design §4): completion 40, review
    /// verdict 15, scorecard sample 0. Nil for an unknown kind.
    public static func awardValue(forKind kind: String, config: CharacterConfig = .default) -> Int? {
        switch kind {
        case "completion":
            return config.completionAward
        case "review_verdict":
            return config.reviewVerdictAward
        case "scorecard_sample":
            return 0
        default:
            return nil
        }
    }

    /// The v1 award kinds of the ledger.
    public static func knownKinds() -> [String] { ["completion", "review_verdict", "scorecard_sample"] }

    /// Whether `kind` is a v1 award kind.
    public static func isKnownKind(_ kind: String) -> Bool { awardValue(forKind: kind) != nil }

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

    /// Read the ledger: the hash chain, in seq order. A missing file is the
    /// honest empty ledger; a row that breaks the chain, a bad seq or an
    /// unreadable file throws (never a silent truncate or skip).
    public func loadEvents() throws -> [EvidenceLedgerEvent] {
        let url = eventsURL()
        guard fileManager.fileExists(atPath: url.path) else { return [] }
        let contents: String
        do {
            contents = try String(contentsOf: url, encoding: .utf8)
        } catch {
            throw EvidenceLedgerError.unreadableLedger(url.path)
        }
        var events: [EvidenceLedgerEvent] = []
        var prevHash = EvidenceLedger.genesisHash()
        var expectedSeq = 1
        for raw in contents.components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty { continue }
            guard let data = line.data(using: .utf8) else { throw EvidenceLedgerError.rowParse(url.path) }
            let event: EvidenceLedgerEvent
            do {
                event = try JSONDecoder().decode(EvidenceLedgerEvent.self, from: data)
            } catch {
                throw EvidenceLedgerError.rowParse(url.path)
            }
            if event.seq != expectedSeq {
                throw EvidenceLedgerError.chainBreak("seq \(event.seq) after \(expectedSeq - 1)")
            }
            if event.prevHash != prevHash {
                throw EvidenceLedgerError.chainBreak("prev_hash mismatch at seq \(event.seq)")
            }
            prevHash = EvidenceLedger.hash(of: event)
            expectedSeq += 1
            events.append(event)
        }
        return events
    }

    /// Append one event to the ledger (tob-only writer): require claim + evidence
    /// + actor (no citation no award), require a known kind, re-validate the
    /// chain, then append under the ledger's serial lock. A broken chain refuses
    /// the append loudly — the file is never truncated or rewritten behind the
    /// chain. The serial queue is the single-writer lock for the ledger file.
    @discardableResult
    public func append(actor: String, kind: String, claim: String, evidence: String) throws -> EvidenceLedgerEvent {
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
            let events = try self.loadEvents()
            let seq = (events.last?.seq ?? 0) + 1
            let prevHash = events.last.map { EvidenceLedger.hash(of: $0) } ?? EvidenceLedger.genesisHash()
            let event = EvidenceLedgerEvent(
                seq: seq,
                ts: EvidenceLedger.iso8601Now(),
                actor: cleanActor,
                kind: kind,
                claim: finalClaim,
                evidence: finalEvidence,
                witness: EvidenceLedger.witness(),
                prevHash: prevHash
            )
            let line = Self.line(of: event) + "\n"
            try self.appendLine(line, to: url)
            return event
        }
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
