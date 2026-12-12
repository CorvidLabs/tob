import Foundation
#if canImport(CryptoKit)
import CryptoKit
#else
import Crypto
#endif

// MARK: - Usage awarding (split from EvidenceLedger.swift for the size lint;
// same type, extension file — no behavior change, 2026-12-08)

extension EvidenceLedger {
    public func recordUsage(actor: String, workItem: String) throws -> EvidenceLedgerEvent {
        try self.append(actor: actor, kind: "usage", claim: "correct tob usage", evidence: workItem, workItem: workItem)
    }

    /// SOURCE 5 (usage-xp-1, review finding 4): one atomic usage pay — dedup,
    /// the cap count and the append all run under the ledger's serial lock (the
    /// flock around load→compute→append), so two concurrent tob processes with
    /// the same claim/verb/target cannot double-pay and a day cannot pass the
    /// day's cap (xp.toml `daily_cap`; the shipped default is 0 = no cap) through
    /// a race. Returns what happened: `.paid` (2 XP row),
    /// `.duplicate` (this exact write already paid), or `.capped` (0-XP row
    /// appended).
    public enum UsagePayOutcome: Sendable, Equatable {
        case paid, duplicate, capped
    }

    public func recordUsageOnce(actor: String, workItem: String, day: String, dailyCap: Int = EvidenceLedger.usageDailyCap) throws -> UsagePayOutcome {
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
            // dailyCap <= 0 = no daily cap (Leif, 2026-12-11: an agent
            // working 24/7 should not be capped — "why would we lock it at a
            // certain amount to discourage its use?"). A positive cap still
            // produces the honest capped rows.
            if dailyCap > 0 && paidToday >= dailyCap {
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

    /// SOURCE 5 (usage-xp-1): the capped row — usage past the configured UTC-day
    /// cap (default the binary's 20) records the honest 0-XP row, plainly marked
    /// capped, under the ledger's flock.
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
}
