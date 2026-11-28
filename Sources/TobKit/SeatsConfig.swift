import Foundation

/**
 * The user seat roster for tob (party-cast-1): the characters the local
 * agent team consists of, read from the user's seats config.
 *
 * The roster lives in `~/.config/tob/seats.toml` — the `[seats.<name>]`
 * tables there carry `harness`, `template`, `model` and `provider` per seat.
 * The `TOB_SEATS` environment variable overrides the path (tests pin it to a
 * temp file). A missing or empty file is an honest empty roster: never a
 * built-in example roster, always a plain pointer to the documented format.
 */

public enum SeatsError: Error, Equatable, CustomStringConvertible {
    case missingRoster(String)
    case unreadableRoster(String)
    case invalidLine(Int, String)
    case unknownSeat(String)

    public var description: String {
        switch self {
        case .missingRoster(let path):
            return "seats config not found: \(path) (no characters are configured; create the file or point TOB_SEATS at it — the documented seats format is the `[seats.<name>]` tables in that file)"
        case .unreadableRoster(let path):
            return "seats config unreadable: \(path) (check the file is UTF-8 TOML)"
        case .invalidLine(let line, let detail):
            return "seats config line \(line) is invalid: \(detail)"
        case .unknownSeat(let name):
            return "unknown seat: \(name) (no [seats.\(name)] entry in the seats config)"
        }
    }
}

/// One configured character seat of the roster: the harness binding, the
/// Herdr template that runs it, the model it names and the provider profile it
/// is bound to (party-cast-1: name, harness, template, model, provider).
public struct SeatsSeat: Sendable, Equatable {
    public let name: String
    public let harness: String
    public let template: String?
    public let model: String?
    public let provider: String?
    /// The seat's declared party role (lead | reviewer | worker | advisor),
    /// from the optional `role` key in its config table. nil = unassigned.
    public let role: String?

    public init(
        name: String,
        harness: String,
        template: String? = nil,
        model: String? = nil,
        provider: String? = nil,
        role: String? = nil
    ) {
        self.name = name
        self.harness = harness
        self.template = template
        self.model = model
        self.provider = provider
        self.role = role
    }
}

/// Reads the roster of characters the local agent team consists of.
public enum SeatsConfig {
    /// The user-config directory that holds the seats config.
    public static let homeDirectory: URL = URL(fileURLWithPath: NSHomeDirectory() + "/.config/tob", isDirectory: true)

    /// The user-config home for one environment: the `TOB_CONFIG_HOME`
    /// override, else the conventional `~/.config/tob`.
    public static func configHome(in environment: [String: String]) -> URL {
        if let raw = environment["TOB_CONFIG_HOME"], !raw.isEmpty {
            return URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: true)
        }
        return homeDirectory
    }

    /// The seats config path: the `TOB_SEATS` override, else
    /// `~/.config/tob/seats.toml`.
    public static func seatsFileURL(env: String?, home: URL = homeDirectory) -> URL {
        if let raw = env, !raw.isEmpty {
            return URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: false)
        }
        return home.appendingPathComponent("seats.toml", isDirectory: false)
    }

    /// Every seat declared in the roster, in config order (sorted by seat
    /// name). A missing or empty file yields an empty roster.
    public static func seats(inHome home: URL = homeDirectory, env: String? = nil) throws -> [SeatsSeat] {
        let tables = try parseTables(inHome: home, env: env)
        var seats: [SeatsSeat] = []
        let prefix = "seats/"
        for key in Array(tables.keys).sorted() where key.hasPrefix(prefix) {
            let name = String(key.dropFirst(prefix.count))
            guard let fields = tables[key] else { continue }
            let harness = fields["harness"] ?? ""
            let template = fields["template"]
            let model = fields["model"]
            let provider = fields["provider"]
            let role = fields["role"]
            let allEmpty = harness.isEmpty && (template ?? "").isEmpty && (model ?? "").isEmpty && (provider ?? "").isEmpty && (role ?? "").isEmpty
            if allEmpty { continue }
            seats.append(
                SeatsSeat(
                    name: name,
                    harness: harness,
                    template: template,
                    model: model,
                    provider: provider,
                    role: role
                )
            )
        }
        return seats
    }

    /// Resolve one seat by name; refuse an unknown seat with a plain error.
    public static func seat(name: String, inHome home: URL = homeDirectory, env: String? = nil) throws -> SeatsSeat {
        let tables = try parseTables(inHome: home, env: env)
        guard let fields = tables["seats/\(name)"] else {
            throw SeatsError.unknownSeat(name)
        }
        let harness = fields["harness"] ?? ""
        guard !harness.isEmpty else { throw SeatsError.unknownSeat(name) }
        return SeatsSeat(
            name: name,
            harness: harness,
            template: fields["template"],
            model: fields["model"],
            provider: fields["provider"]
        )
    }

    /// The flat `path -> fields` view of the seats config.
    static func parseTables(inHome home: URL, env: String? = nil) throws -> [String: [String: String]] {
        let url = seatsFileURL(env: env, home: home)
        var tables: [String: [String: String]] = [:]
        guard FileManager.default.fileExists(atPath: url.path) else { return tables }
        guard let content = try? String(contentsOf: url, encoding: .utf8) else { throw SeatsError.unreadableRoster(url.path) }
        var currentKey = ""
        var fields: [String: String] = [:]
        let lines = content.components(separatedBy: .newlines)
        for (index, rawLine) in lines.enumerated() {
            var line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty || line.hasPrefix("#") { continue }
            if line.hasPrefix("[") && line.hasSuffix("]") {
                let inner = String(line.dropFirst().dropLast())
                let parts = inner.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
                currentKey = parts.joined(separator: "/")
                fields = [:]
                tables[currentKey] = fields
                continue
            }
            guard let eq = line.firstIndex(of: "=") else { throw SeatsError.invalidLine(index + 1, "not a `key = value` line: \(line)") }
            let key = String(line[..<eq]).trimmingCharacters(in: .whitespaces)
            var value = String(line[line.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
            if value.hasPrefix("\"") && value.hasSuffix("\"") && value.count >= 2 { value = String(value.dropFirst().dropLast()) }
            fields[key] = value
            if !currentKey.isEmpty { tables[currentKey] = fields }
        }
        return tables
    }

    // MARK: - character mapping

    /// The character a configured seat stands for: the seat names the
    /// character (`id`), its model, and the harness binding that runs it.
    public static func character(for seat: SeatsSeat) -> Character {
        Character(
            id: seat.name,
            displayName: displayName(for: seat.name),
            glyph: glyph(for: seat.name),
            modelId: seat.model ?? "",
            seat: seat.name
        )
    }

    /// The human-readable character name for a seat id.
    public static func displayName(for seatName: String) -> String {
        let trimmed = seatName.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard !trimmed.isEmpty else { return seatName }
        let lower = trimmed.lowercased()
        return String(lower.prefix(1).uppercased()) + String(lower.dropFirst())
    }

    /// The character glyph for a seat id.
    public static func glyph(for seatName: String) -> String {
        switch seatName.lowercased() {
        case "glm53", "orchestrator", "glm": return "🔮"
        case "qwen38", "qwen", "reviewer", "checker": return "🌙"
        case "flint", "worker", "deep-reviewer": return "⚒"
        default: return "🤖"
        }
    }
}
