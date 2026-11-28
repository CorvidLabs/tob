import Foundation

/**
 * The harness session store — cross-process outcome persistence for the
 * conductor-facing `Harness` trait (party-cast-1 build step 2; the design the
 * trait implements: docs/DESIGN-harness-layer.md §2, DESIGN-party-layer.md
 * §2.5).
 *
 * One session record per session id, at `<root>/<session>.json` under the tob
 * sessions root (`~/.local/share/tob/sessions/`, overridable with the `TOB_SESSIONS`
 * environment variable). The backend writes the record at spawn and at send; a
 * later invocation reads it back, so a turn a previous tob process settled stays
 * answerable after the one-shot conductor command that settled it has exited.
 */

public enum HarnessSessionStoreError: Error, Equatable, CustomStringConvertible {
    case unreadableRecord(String)

    public var description: String {
        switch self {
        case .unreadableRecord(let path):
            return "harness session record unreadable: \(path) (could not decode the stored outcome record)"
        }
    }
}

/// The durable session record for one harness session: the launch outcome plus
/// the settled outcomes per turn.
public struct HarnessSessionRecord: Sendable, Equatable, Codable {
    /// The session identity this record belongs to.
    public let session: String
    /// The launch outcome; nil while a template launch awaits its first send.
    public var launchOutcome: Outcome?
    /// The launch turn a template launch was bound to; nil for turn-less launches.
    public var launchTurn: Int?
    /// The settled outcome per turn, keyed by the turn's string form.
    public var turns: [String: Outcome]

    public init(
        session: String,
        launchOutcome: Outcome? = nil,
        launchTurn: Int? = nil,
        turns: [String: Outcome] = [:]
    ) {
        self.session = session
        self.launchOutcome = launchOutcome
        self.launchTurn = launchTurn
        self.turns = turns
    }

    /// The recorded outcome for one turn, by its numeric turn number; nil when
    /// no tob process ever settled that turn.
    public func outcome(forTurn turn: Int) -> Outcome? {
        turns[String(turn)]
    }
}

/// File-backed session records for the conductor-facing harness trait.
public final class HarnessSessionStore: @unchecked Sendable {
    private let root: URL
    private let fileManager: FileManager
    private let queue = DispatchQueue(label: "tob.harnesssessionstore")

    /// The tob user-store home that holds the sessions root.
    public static let homeDirectory: URL = URL(fileURLWithPath: NSHomeDirectory() + "/.local/share/tob", isDirectory: true)

    public init(root: URL, fileManager: FileManager = FileManager.default) {
        self.root = root
        self.fileManager = fileManager
    }

    /// The sessions root: `~/.local/share/tob/sessions/`, overridable with the
    /// `TOB_SESSIONS` environment variable (tests pass a temp directory).
    public static func sessionStoreRoot(env: String?, home: URL = homeDirectory) -> URL {
        var raw = home.appendingPathComponent("sessions", isDirectory: true).path
        if let env, !env.isEmpty {
            raw = env
        }
        return URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: true)
    }

    /// Read one session's record; nil when no record was written for the session.
    public func load(session: String) throws -> HarnessSessionRecord? {
        let url = recordURL(for: session)
        guard fileManager.fileExists(atPath: url.path) else { return nil }
        guard let data = try? Data(contentsOf: url) else {
            throw HarnessSessionStoreError.unreadableRecord(url.path)
        }
        do {
            return try JSONDecoder().decode(HarnessSessionRecord.self, from: data)
        } catch {
            throw HarnessSessionStoreError.unreadableRecord(url.path)
        }
    }

    /// Write one session's record (a full replace of the session's record).
    public func save(_ record: HarnessSessionRecord) throws {
        let url = recordURL(for: record.session)
        try fileManager.createDirectory(at: root, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(record)
        // Atomic replace: a concurrent reader (another tob process settling the
        // same session) never observes a torn record (the same read-modify-write
        // race class as the ledger — write the full replace atomically, never in
        // place).
        try data.write(to: url, options: .atomic)
    }

    /// Record the launch outcome plus the launch turn for one session.
    public func saveLaunch(session: String, outcome: Outcome?, turn: Int?) throws {
        // The read-modify-write runs under the instance's serial queue so two
        // saves from one process cannot interleave (agent-safety-1 smaller
        // item; cross-process remains atomic-write).
        try queue.sync {
            var record = try load(session: session) ?? HarnessSessionRecord(session: session)
            record.launchOutcome = outcome
            record.launchTurn = turn
            try save(record)
        }
    }

    /// Record the settled outcome for one turn of one session.
    public func saveTurn(session: String, turn: Int, outcome: Outcome) throws {
        try queue.sync {
            var record = try load(session: session) ?? HarnessSessionRecord(session: session)
            record.turns[String(turn)] = outcome
            try save(record)
        }
    }

    // MARK: - internals

    private func recordURL(for session: String) -> URL {
        let safe = session.replacingOccurrences(of: "/", with: "_")
        return root.appendingPathComponent("\(safe).json", isDirectory: false)
    }
}
