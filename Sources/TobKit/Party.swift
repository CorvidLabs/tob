import Foundation
import CryptoKit

/**
 * The party layer's first build slice (party-cast-1 build step 3): the pinned
 * party file, the shipped roles with their hard requirements, and the cast that
 * binds roles to configured seats and refuses loudly (TOB-6) when a role's hard
 * requirements cannot be met (party-cast-1 design: docs/DESIGN-party-layer.md
 * §2, §6; requirements REQ-party-3).
 */

public enum PartyError: Error, Equatable, CustomStringConvertible {
    case castRefused(String)

    public var description: String {
        switch self {
        case .castRefused(let detail):
            return "party cast refused: \(detail)"
        }
    }
}

/// One party seat: the role that fills it, the character that fills it, the
/// configured seat that runs it, and the cast-time binding digest of that seat
/// (the model + provider + harness tuple resolved at cast time, hashed).
public struct PartySeatAssignment: Sendable, Equatable {
    public let role: String
    public let character: String
    public let seat: String
    public let bindingDigest: String

    public init(role: String, character: String, seat: String, bindingDigest: String) {
        self.role = role
        self.character = character
        self.seat = seat
        self.bindingDigest = bindingDigest
    }
}

/// The pinned party file: the composition half (which character fills which
/// party seat) and the seat half (which configured seat fills which party seat,
/// with its cast-time binding digest). Machine store — `~/.local/share/tob/parties/`
/// — never committed (party-cast-1 design: DESIGN-party-layer.md §3, §6 step 7).
public struct PartyFile: Sendable, Equatable {
    public let name: String
    public let seats: [PartySeatAssignment]

    public init(name: String, seats: [PartySeatAssignment]) {
        self.name = name
        self.seats = seats
    }

    /// Render the pinned party file as TOML.
    public func toTOML() -> String {
        var lines: [String] = ["name = \"\(name)\"", ""]
        for seat in seats {
            lines.append("[[seat]]")
            lines.append("role = \"\(seat.role)\"")
            lines.append("character = \"\(seat.character)\"")
            lines.append("seat = \"\(seat.seat)\"")
            lines.append("binding_digest = \"\(seat.bindingDigest)\"")
            lines.append("")
        }
        return lines.joined(separator: "\n") + "\n"
    }

    /// Parse a pinned party file back: the top-level `name` and the `[[seat]]`
    /// array-of-tables entries.
    public static func parseTOML(_ text: String) throws -> PartyFile {
        var name: String? = nil
        var seats: [PartySeatAssignment] = []
        var current = ParsedSeat()
        for rawLine in text.components(separatedBy: "\n") {
            var line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty || line.hasPrefix("#") { continue }
            if line.hasPrefix("[[seat]]") {
                if !current.role.isEmpty || !current.seat.isEmpty { seats.append(Self.seatAssignment(from: current)) }
                current = ParsedSeat()
                continue
            }
            guard let eq = line.firstIndex(of: "=") else { continue }
            let key = String(line[..<eq]).trimmingCharacters(in: .whitespaces)
            var value = String(line[line.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
            if value.hasPrefix("\""), value.hasSuffix("\""), value.count >= 2 { value = String(value.dropFirst().dropLast()) }
            switch key {
            case "name":
                name = value
            case "role":
                current.role = value
            case "character":
                current.character = value
            case "seat":
                current.seat = value
            case "binding_digest":
                current.bindingDigest = value
            default:
                continue
            }
        }
        if !current.role.isEmpty || !current.seat.isEmpty { seats.append(Self.seatAssignment(from: current)) }
        guard let resolved = name else { throw PartyError.castRefused("party file has no name") }
        return PartyFile(name: resolved, seats: seats)
    }

    /// The one `[[seat]]` table as a mutable parse scratch value, then its
    /// typed assignment (the seat's fields are `let` on the assignment).
    private static func seatAssignment(from parsed: ParsedSeat) -> PartySeatAssignment {
        PartySeatAssignment(role: parsed.role, character: parsed.character, seat: parsed.seat, bindingDigest: parsed.bindingDigest)
    }
}

/// The mutable parse scratch for one `[[seat]]` table of a party file.
private struct ParsedSeat {
    var role: String = ""
    var character: String = ""
    var seat: String = ""
    var bindingDigest: String = ""
}

/// File-backed pinned party files for the party layer.
public final class PartyFileStore: @unchecked Sendable {
    private let root: URL
    private let fileManager: FileManager
    private let queue = DispatchQueue(label: "tob.partyfilestore")

    /// The tob user-store home that holds the parties root.
    public static let homeDirectory: URL = TobKit.resolvedHomeDirectory(in: ProcessInfo.processInfo.environment)
        .appendingPathComponent(".local/share/tob", isDirectory: true)

    public init(root: URL, fileManager: FileManager = FileManager.default) {
        self.root = root
        self.fileManager = fileManager
    }

    /// The store root this instance writes under.
    public var rootURL: URL { root }

    /// The parties root: `~/.local/share/tob/parties/`, overridable with the
    /// `TOB_PARTIES` environment variable (tests pass a temp directory).
    public static func partyStoreRoot(env: String?, home: URL = homeDirectory) -> URL {
        var raw = home.appendingPathComponent("parties", isDirectory: true).path
        if let env, !env.isEmpty { raw = env }
        return URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: true)
    }

    /// The binding digest of a seat: the model + provider + harness tuple as
    /// resolved from the user config, hashed (design §6 step 7).
    public static func bindingDigest(seat: SeatsSeat) -> String {
        let payload = "\(seat.model ?? "")|\(seat.provider ?? "")|\(seat.harness)"
        let digest = SHA256.hash(data: Data(payload.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    /// Write the pinned party file for `name`.
    public func save(_ file: PartyFile) throws {
        let url = root.appendingPathComponent("\(file.name).toml", isDirectory: false)
        try fileManager.createDirectory(at: root, withIntermediateDirectories: true)
        try file.toTOML().write(to: url, atomically: true, encoding: .utf8)
    }

    /// Read the pinned party file for `name`; nil when it was not cast yet.
    public func load(name: String) throws -> PartyFile? {
        let url = root.appendingPathComponent("\(name).toml", isDirectory: false)
        guard fileManager.fileExists(atPath: url.path) else { return nil }
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            throw PartyError.castRefused("party file \(name) is unreadable at \(url.path)")
        }
        return try PartyFile.parseTOML(text)
    }
}

/// The cast: bind a shape's roles to configured seats and refuse loudly when a
/// hard requirement cannot be met (TOB-6).
public enum PartyCasting {
    /// The shipped shapes: `solo` (one worker seat) and `three` (orchestrator +
    /// primary-reviewer + worker — the design's main-three formation).
    public static func knownShapes() -> [String] { ["solo", "three"] }

    /// The roles one shape casts, in assign order.
    public static func shapeRoles(_ shape: String) throws -> [String] {
        switch shape {
        case "solo":
            return ["worker"]
        case "three", "trio":
            return ["orchestrator", "primary-reviewer", "worker"]
        default:
            throw PartyError.castRefused("unknown shape \(shape) (known shapes: solo, three)")
        }
    }

    /// The canonical party role vocabulary; a declared seat role outside it is
    /// unknown and the cast refuses it (agent-safety-1 scope 2: the roster has zero
    /// built-in names, so a role comes from the config and is never guessed from a
    /// seat name — and no alias may map a non-role name such as `deep-reviewer` onto
    /// the worker role).
    static func normalizedRole(_ declared: String) -> String? {
        switch declared.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "orchestrator", "lead": return "orchestrator"
        case "primary-reviewer", "reviewer", "checker": return "primary-reviewer"
        case "worker": return "worker"
        case "advisor": return "advisor"
        default: return nil
        }
    }

    /// Cast one party: assign each shape role to a configured seat that declares
    /// it, and validate the hard requirements (the reviewer independence) before
    /// returning the pinned party file.
    public static func cast(name: String, shape: String, seats: [SeatsSeat]) throws -> PartyFile {
        // Config-driven only: a shape's roles are filled from seats that declare
        // them in the one seats config. A shape role with no declaring seat refuses
        // loudly (TOB-6) — there is no built-in name fallback left.
        var assignments: [PartySeatAssignment] = []
        var taken = Set<String>()
        let shapeRolesList = try shapeRoles(shape)
        for role in shapeRolesList {
            guard !assignments.contains(where: { $0.role == role }) else {
                throw PartyError.castRefused("party cast refused: duplicate role \(role) in the roster")
            }
            guard let seat = seats.first(where: { !taken.contains($0.name) && $0.role == role }) else {
                throw PartyError.castRefused("role \(role) has no configured seat in the roster (TOB-6) — declare it in the seats config")
            }
            taken.insert(seat.name)
            assignments.append(PartySeatAssignment(role: role, character: seat.name, seat: seat.name, bindingDigest: PartyFileStore.bindingDigest(seat: seat)))
        }

        let roles = Set(assignments.map { $0.role })

        // The one hard requirement the cast can check today: a reviewer must be
        // independent of the reviewed worker (design §7, level >= 1: different
        // model family). A same-family pair refuses loudly (TOB-6).
        if roles.contains("primary-reviewer") && roles.contains("worker") {
            let reviewer = assignments.first { $0.role == "primary-reviewer" }
            let worker = assignments.first { $0.role == "worker" }
            guard let reviewerSeat = seats.first(where: { $0.name == reviewer?.seat }), let workerSeat = seats.first(where: { $0.name == worker?.seat }) else {
                throw PartyError.castRefused("party cast could not resolve the reviewer and worker seats")
            }
            guard PartyFileStore.bindingDigest(seat: reviewerSeat) != PartyFileStore.bindingDigest(seat: workerSeat) else {
                throw PartyError.castRefused("reviewer independence unmet: the primary-reviewer seat \(reviewerSeat.name) is the same model family as the worker seat \(workerSeat.name); a level-1 review needs a different family (TOB-6)")
            }
        }

        return PartyFile(name: name, seats: assignments)
    }
}
